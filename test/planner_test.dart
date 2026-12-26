import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/models.dart';
import 'package:amphion/src/core/result.dart';
import 'package:amphion/src/sync/planner.dart';

SyncPairConfig _makePair({
  SyncMode mode = SyncMode.twoWay,
  ConflictStrategy conflictStrategy = ConflictStrategy.keepBoth,
  SyncFilter filter = const SyncFilter(),
  SyncConstraints constraints = const SyncConstraints(),
}) {
  final now = DateTime.utc(2026, 12, 26, 10, 0, 0);
  return SyncPairConfig(
    id: 'pair-1',
    accountId: 'acc-1',
    accountEmail: 'utente@example.com',
    name: 'Test',
    localPath: '/storage/emulated/0/Docs',
    driveFolderId: 'drive-root',
    driveFolderName: 'Docs',
    mode: mode,
    conflictStrategy: conflictStrategy,
    filter: filter,
    constraints: constraints,
    createdAt: now,
    updatedAt: now,
  );
}

LocalEntry _localFile(
  String path, {
  int size = 10,
  int modifiedMs = 10000,
  String? md5,
}) =>
    LocalEntry(
      relativePath: path,
      isDir: false,
      size: size,
      modifiedMs: modifiedMs,
      md5: md5,
    );

RemoteEntry _remoteFile(
  String id,
  String path, {
  int size = 10,
  int modifiedMs = 10000,
  String? md5,
  int version = 1,
  bool canTrash = true,
}) =>
    RemoteEntry(
      id: id,
      relativePath: path,
      name: path.split('/').last,
      isDir: false,
      mimeType: 'application/octet-stream',
      size: size,
      modifiedMs: modifiedMs,
      md5: md5,
      version: version,
      canTrash: canTrash,
    );

SyncEntryRecord _baseEntry(
  String path, {
  String remoteId = 'r-1',
  int size = 10,
  int modifiedMs = 10000,
  String? md5,
  int version = 1,
  bool localDeleted = false,
  bool remoteDeleted = false,
}) =>
    SyncEntryRecord(
      pairId: 'pair-1',
      relativePath: path,
      driveFileId: remoteId,
      baseLocalSize: size,
      baseLocalModifiedMs: modifiedMs,
      baseLocalMd5: md5,
      baseRemoteId: remoteId,
      baseRemoteMd5: md5,
      baseRemoteVersion: version,
      baseRemoteModifiedMs: modifiedMs,
      localDeleted: localDeleted,
      remoteDeleted: remoteDeleted,
      lastSyncedAt: DateTime.utc(2026, 12, 26, 9, 0, 0),
    );

void main() {
  final fixedNow = DateTime(2026, 12, 26, 12, 0, 0);

  group('Guardia 3 stati e filtri di sicurezza', () {
    test('local.rootState == unknown produce piano vuoto e zero delete', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.downloadMirror),
        local: const LocalScanResult(
          rootState: ReadState.unknown,
          error: 'Permesso negato',
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-1', 'a.txt')],
        ),
        baseEntries: [_baseEntry('a.txt')],
        now: fixedNow,
      );

      expect(plan.isEmpty, isTrue);
      expect(plan.deletionsLocal, isEmpty);
      expect(plan.deletionsRemote, isEmpty);
      expect(plan.warnings, isNotEmpty);
    });

    test('remote.rootState == unknown produce piano vuoto e zero delete', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.uploadMirror),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('a.txt')],
        ),
        remote: const RemoteScanResult(
          rootState: ReadState.unknown,
          error: 'Timeout di rete',
        ),
        baseEntries: [_baseEntry('a.txt')],
        now: fixedNow,
      );

      expect(plan.isEmpty, isTrue);
      expect(plan.deletionsLocal, isEmpty);
      expect(plan.deletionsRemote, isEmpty);
      expect(plan.warnings, isNotEmpty);
    });

    test('.nomedia aggiunto dopo la prima sync non cancella mai i file esclusi', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: const LocalScanResult(
          rootState: ReadState.present,
          entries: [],
          nomediaDirs: {'privati'},
          excludedPaths: {'privati/segreto.jpg'},
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-1', 'privati/segreto.jpg')],
        ),
        baseEntries: [_baseEntry('privati/segreto.jpg', remoteId: 'r-1')],
        now: fixedNow,
      );

      expect(plan.skippedExcluded, greaterThanOrEqualTo(2));
      expect(plan.deletionsRemote, isEmpty);
      expect(plan.deletionsLocal, isEmpty);
    });

    test('skipHidden: false non sincronizza mai .amphion-trash/ o .amphion-sync.lock', () {
      final plan = computeSyncPlan(
        pair: _makePair(
          mode: SyncMode.twoWay,
          filter: const SyncFilter(skipHidden: false),
        ),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [
            _localFile('.amphion-trash/2026-12-26/vecchio.txt'),
            _localFile('.amphion-sync.lock'),
            _localFile('.env'),
          ],
        ),
        remote: const RemoteScanResult(rootState: ReadState.present),
        baseEntries: const [],
        now: fixedNow,
      );

      final uploadedPaths = plan.uploads.map((a) => a.relativePath).toList();
      expect(uploadedPaths, equals(['.env']));
      expect(plan.skippedExcluded, equals(2));
    });
  });

  group('Tutte le 7 modalità di sincronizzazione', () {
    test('twoWay propaga upload, download e cancellazioni coerenti con la base', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [
            _localFile('new_local.txt'),
            _localFile('deleted_remote.txt', md5: 'aaa'),
          ],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [
            _remoteFile('r-new', 'new_remote.txt'),
            _remoteFile('r-del', 'deleted_local.txt', md5: 'bbb'),
          ],
        ),
        baseEntries: [
          _baseEntry('deleted_remote.txt', remoteId: 'r-1', md5: 'aaa'),
          _baseEntry('deleted_local.txt', remoteId: 'r-del', md5: 'bbb'),
        ],
        now: fixedNow,
      );

      expect(plan.uploads.map((a) => a.relativePath), equals(['new_local.txt']));
      expect(plan.downloads.map((a) => a.relativePath), equals(['new_remote.txt']));
      expect(
        plan.deletionsLocal.map((a) => a.relativePath),
        equals(['deleted_remote.txt']),
      );
      expect(
        plan.deletionsRemote.map((a) => a.relativePath),
        equals(['deleted_local.txt']),
      );
    });

    test('uploadOnly carica nuovi/modificati e non elimina né scarica', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.uploadOnly),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [
            _localFile('nuovo.txt', md5: 'n1'),
            _localFile('rimosso_su_drive.txt', md5: 'same'),
          ],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-only', 'solo_remoto.txt', md5: 'rem')],
        ),
        baseEntries: [
          _baseEntry('rimosso_su_drive.txt', remoteId: 'r-gone', md5: 'same'),
        ],
        now: fixedNow,
      );

      expect(plan.uploads.map((a) => a.relativePath), equals(['nuovo.txt']));
      expect(plan.downloads, isEmpty);
      expect(plan.deletionsLocal, isEmpty);
      expect(plan.deletionsRemote, isEmpty);
      expect(
        plan.actions.any(
          (a) =>
              a.relativePath == 'rimosso_su_drive.txt' &&
              a.type == SyncActionType.skip,
        ),
        isTrue,
      );
    });

    test('uploadThenDelete pianifica upload senza ri-caricare file già rimossi', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.uploadThenDelete),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [
            _localFile('da_caricare.txt', md5: 'u1'),
            _localFile('gia_rimosso.txt', md5: 'old'),
          ],
        ),
        remote: const RemoteScanResult(rootState: ReadState.present),
        baseEntries: [
          _baseEntry(
            'gia_rimosso.txt',
            remoteId: 'r-gone',
            md5: 'old',
            remoteDeleted: true,
          ),
        ],
        now: fixedNow,
      );

      expect(plan.uploads.map((a) => a.relativePath), equals(['da_caricare.txt']));
      expect(plan.uploads.single.reason, contains('rimuovi locale'));
      expect(
        plan.actions.any(
          (a) => a.relativePath == 'gia_rimosso.txt' && a.type == SyncActionType.skip,
        ),
        isTrue,
      );
    });

    test('downloadOnly scarica nuovi/modificati e non carica né elimina', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.downloadOnly),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('solo_locale.txt', md5: 'loc')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [
            _remoteFile('r-new', 'nuovo_remoto.txt', md5: 'r1'),
            _remoteFile('r-same', 'rimosso_locale.txt', md5: 'same'),
          ],
        ),
        baseEntries: [
          _baseEntry('rimosso_locale.txt', remoteId: 'r-same', md5: 'same'),
        ],
        now: fixedNow,
      );

      expect(plan.downloads.map((a) => a.relativePath), equals(['nuovo_remoto.txt']));
      expect(plan.uploads, isEmpty);
      expect(plan.deletionsLocal, isEmpty);
      expect(plan.deletionsRemote, isEmpty);
    });

    test('downloadThenDelete pianifica download senza ri-scaricare file rimossi in locale', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.downloadThenDelete),
        local: const LocalScanResult(rootState: ReadState.present),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [
            _remoteFile('r-new', 'da_scaricare.txt', md5: 'd1'),
            _remoteFile('r-old', 'gia_rimosso_locale.txt', md5: 'old'),
          ],
        ),
        baseEntries: [
          _baseEntry(
            'gia_rimosso_locale.txt',
            remoteId: 'r-old',
            md5: 'old',
            localDeleted: true,
          ),
        ],
        now: fixedNow,
      );

      expect(
        plan.downloads.map((a) => a.relativePath),
        equals(['da_scaricare.txt']),
      );
      expect(plan.downloads.single.reason, contains('rimuovi remoto'));
    });

    test('uploadMirror allinea Drive eliminando i file extra', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.uploadMirror),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('nuovo.txt', md5: 'aaa')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-extra', 'extra.txt', md5: 'bbb')],
        ),
        baseEntries: const [],
        now: fixedNow,
      );

      expect(plan.uploads.map((a) => a.relativePath), equals(['nuovo.txt']));
      expect(plan.deletionsRemote.map((a) => a.relativePath), equals(['extra.txt']));
    });

    test('uploadMirror con file remoto canTrash == false emette skip e warning', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.uploadMirror),
        local: const LocalScanResult(rootState: ReadState.present),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [
            _remoteFile('r-ro', 'condiviso.txt', canTrash: false),
          ],
        ),
        baseEntries: const [],
        now: fixedNow,
      );

      expect(plan.deletionsRemote, isEmpty);
      expect(plan.actions.single.type, equals(SyncActionType.skip));
      expect(plan.actions.single.canTrashRemote, isFalse);
      expect(plan.warnings.any((w) => w.contains('permessi insufficienti')), isTrue);
    });

    test('downloadMirror allinea locale eliminando i file extra', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.downloadMirror),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('extra_locale.txt', md5: 'loc')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-1', 'da_drive.txt', md5: 'rem')],
        ),
        baseEntries: const [],
        now: fixedNow,
      );

      expect(plan.downloads.map((a) => a.relativePath), equals(['da_drive.txt']));
      expect(
        plan.deletionsLocal.map((a) => a.relativePath),
        equals(['extra_locale.txt']),
      );
    });
  });

  group('Tolleranza FAT32, MD5 echo prevention e collisioni', () {
    test('tolleranza timestamp FAT32 (±2s) non genera falsi upload/download', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('foto.jpg', size: 1024, modifiedMs: 12000)],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-1', 'foto.jpg', size: 1024, modifiedMs: 10500)],
        ),
        baseEntries: [
          _baseEntry('foto.jpg', remoteId: 'r-1', size: 1024, modifiedMs: 10000),
        ],
        now: fixedNow,
      );

      expect(plan.uploads, isEmpty);
      expect(plan.downloads, isEmpty);
      expect(plan.conflicts, isEmpty);
    });

    test('MD5 identico evita echo anche con timestamp molto diversi', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('doc.pdf', size: 500, modifiedMs: 99999, md5: 'abc')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-1', 'doc.pdf', size: 500, modifiedMs: 1000, md5: 'ABC')],
        ),
        baseEntries: [
          _baseEntry(
            'doc.pdf',
            remoteId: 'r-1',
            size: 500,
            modifiedMs: 1000,
            md5: 'abc',
          ),
        ],
        now: fixedNow,
      );

      expect(plan.uploads, isEmpty);
      expect(plan.downloads, isEmpty);
      expect(plan.conflicts, isEmpty);
    });

    test('collisioni case-insensitive e duplicati su Drive emettono collision senza sovrascrivere', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('Report.txt')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [
            _remoteFile('r-1', 'Report.txt'),
            _remoteFile('r-2', 'report.txt'),
          ],
          collisions: const ['dup.txt'],
        ),
        baseEntries: const [],
        now: fixedNow,
      );

      expect(plan.uploads, isEmpty);
      expect(plan.downloads, isEmpty);
      expect(plan.deletionsLocal, isEmpty);
      expect(plan.deletionsRemote, isEmpty);
      expect(plan.collisions.map((a) => a.relativePath), containsAll(['dup.txt', 'report.txt']));
    });
  });

  group('Correlazione rename/spostamento per driveFileId', () {
    test('genera renameLocal invece di deleteLocal + download', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('vecchio.txt', md5: 'same')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('file-42', 'cartella/nuovo.txt', md5: 'same')],
        ),
        baseEntries: [
          _baseEntry('vecchio.txt', remoteId: 'file-42', md5: 'same'),
        ],
        now: fixedNow,
      );

      expect(plan.deletionsLocal, isEmpty);
      expect(plan.downloads, isEmpty);
      final rename = plan.actions.singleWhere((a) => a.type == SyncActionType.renameLocal);
      expect(rename.relativePath, equals('vecchio.txt'));
      expect(rename.targetRelativePath, equals('cartella/nuovo.txt'));
      expect(rename.remoteFileId, equals('file-42'));
    });
  });

  group('Tutte le strategie di conflitto', () {
    LocalScanResult locMod({int size = 100, int modifiedMs = 20000}) => LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('nota.txt', size: size, modifiedMs: modifiedMs, md5: 'loc')],
        );
    RemoteScanResult remMod({int size = 200, int modifiedMs = 30000}) => RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-1', 'nota.txt', size: size, modifiedMs: modifiedMs, md5: 'rem')],
        );
    final base = [_baseEntry('nota.txt', remoteId: 'r-1', size: 50, modifiedMs: 10000, md5: 'base')];

    test('keepBoth rinomina locale e scarica remoto', () {
      final plan = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.keepBoth),
        local: locMod(),
        remote: remMod(),
        baseEntries: base,
        now: fixedNow,
      );

      expect(plan.actions.any((a) => a.type == SyncActionType.renameLocal), isTrue);
      expect(plan.downloads.map((a) => a.relativePath), equals(['nota.txt']));
    });

    test('keepNewest vince il timestamp più recente', () {
      final remoteWins = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.keepNewest),
        local: locMod(modifiedMs: 20000),
        remote: remMod(modifiedMs: 30000),
        baseEntries: base,
        now: fixedNow,
      );
      expect(remoteWins.downloads, hasLength(1));

      final localWins = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.keepNewest),
        local: locMod(modifiedMs: 40000),
        remote: remMod(modifiedMs: 30000),
        baseEntries: base,
        now: fixedNow,
      );
      expect(localWins.uploads, hasLength(1));
    });

    test('keepLargest vince la dimensione maggiore', () {
      final remoteWins = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.keepLargest),
        local: locMod(size: 100),
        remote: remMod(size: 250),
        baseEntries: base,
        now: fixedNow,
      );
      expect(remoteWins.downloads, hasLength(1));

      final localWins = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.keepLargest),
        local: locMod(size: 500),
        remote: remMod(size: 250),
        baseEntries: base,
        now: fixedNow,
      );
      expect(localWins.uploads, hasLength(1));
    });

    test('skip lascia invariati entrambi i lati', () {
      final plan = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.skip),
        local: locMod(),
        remote: remMod(),
        baseEntries: base,
        now: fixedNow,
      );

      expect(plan.actions.single.type, equals(SyncActionType.skip));
      expect(plan.uploads, isEmpty);
      expect(plan.downloads, isEmpty);
    });

    test('ask registra un azione conflict', () {
      final plan = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.ask),
        local: locMod(),
        remote: remMod(),
        baseEntries: base,
        now: fixedNow,
      );

      expect(plan.conflicts, hasLength(1));
      expect(plan.conflicts.single.relativePath, equals('nota.txt'));
    });

    test('conflitto delete-vs-modify in twoWay conserva sempre i dati', () {
      final keepPlan = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.keepNewest),
        local: locMod(),
        remote: const RemoteScanResult(rootState: ReadState.present),
        baseEntries: base,
        now: fixedNow,
      );
      expect(keepPlan.uploads.map((a) => a.relativePath), equals(['nota.txt']));

      final askPlan = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.ask),
        local: const LocalScanResult(rootState: ReadState.present),
        remote: remMod(),
        baseEntries: base,
        now: fixedNow,
      );
      expect(askPlan.conflicts.map((a) => a.relativePath), equals(['nota.txt']));

      final skipPlan = computeSyncPlan(
        pair: _makePair(conflictStrategy: ConflictStrategy.skip),
        local: locMod(),
        remote: const RemoteScanResult(rootState: ReadState.present),
        baseEntries: base,
        now: fixedNow,
      );
      expect(skipPlan.actions.single.type, equals(SyncActionType.skip));
    });
  });

  group('baselineOnly e kill switch', () {
    test('baselineOnly ("Assume identical") emette solo recordBase', () {
      final plan = computeSyncPlan(
        pair: _makePair(mode: SyncMode.twoWay),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: [_localFile('a.txt'), _localFile('solo_loc.txt')],
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: [_remoteFile('r-a', 'a.txt'), _remoteFile('r-b', 'solo_rem.txt')],
        ),
        baseEntries: const [],
        baselineOnly: true,
        now: fixedNow,
      );

      expect(plan.recordBases.map((a) => a.relativePath), equals(['a.txt']));
      expect(plan.uploads, isEmpty);
      expect(plan.downloads, isEmpty);
      expect(plan.deletionsLocal, isEmpty);
      expect(plan.deletionsRemote, isEmpty);
    });

    test('kill switch scatta su maxDeleteCount', () {
      final base = List.generate(
        5,
        (i) => _baseEntry('f$i.txt', remoteId: 'r-$i'),
      );
      final plan = computeSyncPlan(
        pair: _makePair(
          mode: SyncMode.twoWay,
          constraints: const SyncConstraints(maxDeleteCount: 3, maxDeletePercent: 1.0),
        ),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: List.generate(5, (i) => _localFile('f$i.txt')),
        ),
        remote: const RemoteScanResult(rootState: ReadState.present),
        baseEntries: base,
        now: fixedNow,
      );

      expect(plan.abortedKillSwitch, isTrue);
      expect(plan.killSwitchReason, isNotNull);
    });

    test('kill switch scatta su maxDeletePercent quando totalDeletes >= 5', () {
      final base = List.generate(
        10,
        (i) => _baseEntry('f$i.txt', remoteId: 'r-$i'),
      );
      // 6 eliminazioni su 10 (60% > 50%), ma sotto maxDeleteCount (25).
      final survivingLocal = List.generate(4, (i) => _localFile('f$i.txt'));
      final plan = computeSyncPlan(
        pair: _makePair(
          mode: SyncMode.twoWay,
          constraints: const SyncConstraints(maxDeleteCount: 25, maxDeletePercent: 0.5),
        ),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: survivingLocal,
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: List.generate(10, (i) => _remoteFile('r-$i', 'f$i.txt')),
        ),
        baseEntries: base,
        now: fixedNow,
      );

      expect(plan.abortedKillSwitch, isTrue);
      expect(plan.killSwitchReason, contains('60.0%'));

      // Con conferma manuale il piano non è abortito.
      final confirmed = computeSyncPlan(
        pair: _makePair(
          mode: SyncMode.twoWay,
          constraints: const SyncConstraints(maxDeleteCount: 25, maxDeletePercent: 0.5),
        ),
        local: LocalScanResult(
          rootState: ReadState.present,
          entries: survivingLocal,
        ),
        remote: RemoteScanResult(
          rootState: ReadState.present,
          entries: List.generate(10, (i) => _remoteFile('r-$i', 'f$i.txt')),
        ),
        baseEntries: base,
        confirmMassDelete: true,
        now: fixedNow,
      );
      expect(confirmed.abortedKillSwitch, isFalse);
    });
  });
}
