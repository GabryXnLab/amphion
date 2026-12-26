import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/lock.dart';
import 'package:amphion/src/core/models.dart';
import 'package:amphion/src/data/db/database.dart';
import 'package:amphion/src/data/device_fs.dart';
import 'package:amphion/src/drive/drive_remote.dart';
import 'package:amphion/src/sync/engine.dart';

const _localRoot = '/test/local';
const _remoteRootId = 'root';

SyncPairConfig _makePair({
  String id = 'pair-1',
  String accountId = 'acc-1',
  String email = 'utente@example.com',
  SyncMode mode = SyncMode.twoWay,
  ConflictStrategy conflictStrategy = ConflictStrategy.keepBoth,
  SyncConstraints constraints = const SyncConstraints(),
}) {
  final now = DateTime.utc(2026, 12, 26, 10, 0, 0);
  return SyncPairConfig(
    id: id,
    accountId: accountId,
    accountEmail: email,
    name: 'Test Pair',
    localPath: _localRoot,
    driveFolderId: _remoteRootId,
    driveFolderName: 'Root',
    mode: mode,
    conflictStrategy: conflictStrategy,
    constraints: constraints,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late AmphionDatabase db;
  late InMemoryLocalFs localFs;
  late InMemoryRemoteFs remoteFs;
  late Directory lockDir;
  late SyncLock lock;
  late SyncEngine engine;

  setUp(() async {
    db = AmphionDatabase.forTesting(NativeDatabase.memory());
    localFs = InMemoryLocalFs();
    remoteFs = InMemoryRemoteFs(rootId: _remoteRootId);
    lockDir = await Directory.systemTemp.createTemp('amphion_engine_test_');
    lock = SyncLock(lockDir);
    engine = SyncEngine(
      db: db,
      localFs: localFs,
      remoteFactory: (_) => remoteFs,
      lock: lock,
    );

    await db.upsertAccount(
      DriveAccountInfo(
        id: 'acc-1',
        email: 'utente@example.com',
        createdAt: DateTime.utc(2026, 12, 26, 9, 0, 0),
      ),
    );
  });

  tearDown(() async {
    await db.close();
    if (await lockDir.exists()) {
      await lockDir.delete(recursive: true);
    }
  });

  group('SyncEngine - twoWay end-to-end', () {
    test('propaga upload nuovo locale, download nuovo remoto e modifica successiva', () async {
      final pair = _makePair(mode: SyncMode.twoWay);
      await db.upsertPair(pair);

      localFs.putFile(_localRoot, 'locale.txt', utf8.encode('ciao-locale'), modifiedMs: 10000);
      remoteFs.seedFile(
        id: 'r-1',
        name: 'remoto.txt',
        bytes: utf8.encode('ciao-remoto'),
        modifiedTime: DateTime.fromMillisecondsSinceEpoch(10000),
      );

      final firstRun = await engine.run(pair);
      expect(firstRun.status, equals(SyncRunStatus.completed));
      expect(firstRun.uploaded, equals(1));
      expect(firstRun.downloaded, equals(1));

      expect(
        utf8.decode(localFs.peekBytes(_localRoot, 'remoto.txt')!),
        equals('ciao-remoto'),
      );
      final remoteScan = await remoteFs.scan(_remoteRootId, pair.filter);
      expect(
        remoteScan.entries.any((e) => e.relativePath == 'locale.txt'),
        isTrue,
      );

      // Seconda sync dopo modifica locale.
      localFs.putFile(_localRoot, 'locale.txt', utf8.encode('modificato'), modifiedMs: 20000);
      final secondRun = await engine.run(pair);
      expect(secondRun.status, equals(SyncRunStatus.completed));
      expect(secondRun.uploaded, equals(1));
      expect(secondRun.downloaded, equals(0));
    });

    test('gestisce conflitto keepBoth conservando entrambe le copie', () async {
      final pair = _makePair(
        mode: SyncMode.twoWay,
        conflictStrategy: ConflictStrategy.keepBoth,
      );
      await db.upsertPair(pair);

      localFs.putFile(_localRoot, 'nota.txt', utf8.encode('versione-locale'), modifiedMs: 10000);
      remoteFs.seedFile(
        id: 'r-nota',
        name: 'nota.txt',
        bytes: utf8.encode('versione-remota'),
        modifiedTime: DateTime.fromMillisecondsSinceEpoch(15000),
      );

      final run = await engine.run(pair);
      expect(run.status, isIn([SyncRunStatus.completed, SyncRunStatus.completedWithWarnings]));
      expect(
        utf8.decode(localFs.peekBytes(_localRoot, 'nota.txt')!),
        equals('versione-remota'),
      );

      final scan = await localFs.scan(_localRoot, pair.filter);
      expect(
        scan.entries.any((e) => e.relativePath.contains('(conflict ')),
        isTrue,
      );
    });

    test('gestisce conflitto ask e risoluzione manuale tramite resolveConflict', () async {
      final pair = _makePair(
        mode: SyncMode.twoWay,
        conflictStrategy: ConflictStrategy.ask,
      );
      await db.upsertPair(pair);

      localFs.putFile(_localRoot, 'conflitto.txt', utf8.encode('loc'), modifiedMs: 10000);
      remoteFs.seedFile(
        id: 'r-conf',
        name: 'conflitto.txt',
        bytes: utf8.encode('rem'),
        modifiedTime: DateTime.fromMillisecondsSinceEpoch(20000),
      );

      final run = await engine.run(pair);
      expect(run.conflicts, equals(1));

      final open = await db.getOpenConflicts(pairId: pair.id);
      expect(open, hasLength(1));
      expect(open.single.relativePath, equals('conflitto.txt'));

      await engine.resolveConflict(
        open.single,
        pair,
        'remote',
      );

      final remaining = await db.getOpenConflicts(pairId: pair.id);
      expect(remaining, isEmpty);
      expect(
        utf8.decode(localFs.peekBytes(_localRoot, 'conflitto.txt')!),
        equals('rem'),
      );
    });
  });

  group('SyncEngine - race condition in uploadThenDelete e downloadThenDelete', () {
    test('uploadThenDelete non cancella il file locale modificato durante upload', () async {
      final pair = _makePair(
        mode: SyncMode.uploadThenDelete,
        constraints: const SyncConstraints(useLocalTrash: false),
      );
      await db.upsertPair(pair);

      localFs.putFile(_localRoot, 'foto.jpg', utf8.encode('vecchia'), modifiedMs: 10000);
      final racingEngine = SyncEngine(
        db: db,
        localFs: localFs,
        remoteFactory: (_) => _UploadHookRemoteFs(
          remoteFs,
          onAfterUpload: () {
            // Simula una scrittura concorrente dell'utente durante upload.
            localFs.putFile(_localRoot, 'foto.jpg', utf8.encode('nuova-modifica'), modifiedMs: 25000);
          },
        ),
        lock: lock,
      );

      await racingEngine.run(pair);

      final survived = localFs.peekBytes(_localRoot, 'foto.jpg');
      expect(survived, isNotNull);
      expect(utf8.decode(survived!), equals('nuova-modifica'));
    });

    test('downloadThenDelete non cestina il file remoto modificato durante download', () async {
      final pair = _makePair(mode: SyncMode.downloadThenDelete);
      await db.upsertPair(pair);

      final seeded = remoteFs.seedFile(
        id: 'r-race',
        name: 'video.mp4',
        bytes: utf8.encode('v1'),
        modifiedTime: DateTime.fromMillisecondsSinceEpoch(10000),
      );
      localFs.onAfterWrite = (root, rel) async {
        // Simula aggiornamento remoto concorrente prima della verifica e cestino.
        remoteFs.mutateFile(
          seeded.id,
          bytes: utf8.encode('v2-nuovo'),
          modifiedTime: DateTime.fromMillisecondsSinceEpoch(30000),
        );
      };

      await engine.run(pair);

      final remoteAfter = await remoteFs.getFile(seeded.id);
      expect(remoteAfter, isNotNull);
      expect(remoteAfter!.trashed, isFalse);
    });
  });

  group('SyncEngine - cestino locale e dryRun', () {
    test('useLocalTrash = true sposta in .amphion-trash/ e crea .nomedia', () async {
      final pair = _makePair(
        mode: SyncMode.downloadMirror,
        constraints: const SyncConstraints(useLocalTrash: true),
      );
      await db.upsertPair(pair);

      localFs.putFile(_localRoot, 'extra.txt', utf8.encode('spazzatura'), modifiedMs: 10000);

      final run = await engine.run(pair);
      expect(run.deleted, equals(1));
      expect(localFs.peekBytes(_localRoot, 'extra.txt'), isNull);
      expect(localFs.peekBytes(_localRoot, '.amphion-trash/.nomedia'), isNotNull);

      final today = DateTime.now();
      final day =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      expect(
        localFs.peekBytes(_localRoot, '.amphion-trash/$day/extra.txt'),
        equals(utf8.encode('spazzatura')),
      );
    });

    test('dryRun = true non modifica né localFs né remoteFs', () async {
      final pair = _makePair(mode: SyncMode.twoWay);
      await db.upsertPair(pair);

      localFs.putFile(_localRoot, 'solo_locale.txt', utf8.encode('loc'), modifiedMs: 10000);
      remoteFs.seedFile(
        id: 'r-only',
        name: 'solo_remoto.txt',
        bytes: utf8.encode('rem'),
        modifiedTime: DateTime.fromMillisecondsSinceEpoch(10000),
      );

      final previewPlan = await engine.preview(pair);
      expect(previewPlan.uploads, hasLength(1));
      expect(previewPlan.downloads, hasLength(1));

      final dryRunSummary = await engine.run(pair, dryRun: true);
      expect(dryRunSummary.isDryRun, isTrue);

      expect(localFs.peekBytes(_localRoot, 'solo_remoto.txt'), isNull);
      final remoteScan = await remoteFs.scan(_remoteRootId, pair.filter);
      expect(remoteScan.entries.map((e) => e.relativePath), equals(['solo_remoto.txt']));
    });
  });

  group('AmphionDatabase - FK cascade e pruneOldRuns', () {
    test('deleteAccount rimuove in cascata coppie, entry, conflitti, run e log', () async {
      final pair = _makePair();
      await db.upsertPair(pair);
      await db.upsertEntry(
        SyncEntryRecord(
          pairId: pair.id,
          relativePath: 'a.txt',
          driveFileId: 'r-a',
          lastSyncedAt: DateTime.utc(2026, 12, 26),
        ),
      );
      await db.insertConflict(pairId: pair.id, relativePath: 'a.txt');
      final runId = await db.createRun(pairId: pair.id);
      await db.insertLog(runId: runId, level: 'info', message: 'avvio');

      await db.deleteAccount('acc-1');

      expect(await db.getPairs(), isEmpty);
      expect(await db.getEntriesForPair(pair.id), isEmpty);
      expect(await db.getOpenConflicts(pairId: pair.id), isEmpty);
      expect(await db.getRunsForPair(pair.id), isEmpty);
      expect(await db.getLogsForRun(runId), isEmpty);
    });

    test('pruneOldRuns rimuove run vecchie e in eccesso preservando quelle running', () async {
      final pair = _makePair();
      await db.upsertPair(pair);

      // Run vecchia oltre keepDays.
      final oldRunId = await db.createRun(
        pairId: pair.id,
        startedAt: DateTime.now().toUtc().subtract(const Duration(days: 45)),
      );
      await db.finishRun(runId: oldRunId, status: SyncRunStatus.completed);
      await db.insertLog(runId: oldRunId, level: 'info', message: 'vecchia');

      // 4 run concluse recenti (ne vogliamo tenere solo 2).
      final recentIds = <int>[];
      for (var i = 0; i < 4; i++) {
        final id = await db.createRun(
          pairId: pair.id,
          startedAt: DateTime.now().toUtc().subtract(Duration(hours: i + 1)),
        );
        await db.finishRun(runId: id, status: SyncRunStatus.completed);
        recentIds.add(id);
      }

      // Run ancora in esecuzione: non deve mai essere eliminata.
      final runningId = await db.createRun(
        pairId: pair.id,
        startedAt: DateTime.now().toUtc().subtract(const Duration(days: 60)),
      );

      final removed = await db.pruneOldRuns(keepPerPair: 2, keepDays: 30);
      expect(removed, equals(3));
      expect(await db.getRunById(oldRunId), isNull);
      expect(await db.getLogsForRun(oldRunId), isEmpty);
      expect(await db.getRunById(runningId), isNotNull);

      final remaining = await db.getRunsForPair(pair.id);
      expect(remaining.length, equals(3)); // 2 recenti concluse + 1 running
      expect(
        remaining.map((r) => r.runId),
        containsAll([recentIds[0].toString(), recentIds[1].toString(), runningId.toString()]),
      );
    });
  });
}

class _UploadHookRemoteFs implements RemoteFs {
  _UploadHookRemoteFs(this._inner, {required this.onAfterUpload});

  final RemoteFs _inner;
  final void Function() onAfterUpload;

  @override
  Future<RemoteScanResult> scan(String rootFolderId, SyncFilter filter) =>
      _inner.scan(rootFolderId, filter);

  @override
  Future<RemoteEntry?> getFile(String fileId) => _inner.getFile(fileId);

  @override
  Future<RemoteEntry> createFolder(String parentId, String name) =>
      _inner.createFolder(parentId, name);

  @override
  Future<RemoteEntry> uploadFile({
    required String parentId,
    required String name,
    required int totalSize,
    required Stream<List<int>> Function(int offset) openFromOffset,
    String? existingFileId,
    DateTime? modifiedTime,
    void Function(int sent, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final result = await _inner.uploadFile(
      parentId: parentId,
      name: name,
      totalSize: totalSize,
      openFromOffset: openFromOffset,
      existingFileId: existingFileId,
      modifiedTime: modifiedTime,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    onAfterUpload();
    return result;
  }

  @override
  Future<Stream<List<int>>> openDownload(String fileId, {int offset = 0}) =>
      _inner.openDownload(fileId, offset: offset);

  @override
  Future<void> trashFile(String fileId) => _inner.trashFile(fileId);

  @override
  Future<RemoteEntry> renameOrMove(
    String fileId, {
    String? newName,
    String? newParentId,
    String? oldParentId,
  }) =>
      _inner.renameOrMove(
        fileId,
        newName: newName,
        newParentId: newParentId,
        oldParentId: oldParentId,
      );
}
