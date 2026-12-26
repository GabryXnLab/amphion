import 'dart:async';

import 'package:drift/drift.dart' show Value;

import '../core/lock.dart';
import '../core/models.dart';
import '../core/path_utils.dart';
import '../core/result.dart';
import '../data/db/database.dart';
import '../data/device_fs.dart';
import '../drive/drive_models.dart';
import '../drive/drive_remote.dart';
import 'planner.dart';

/// Motore di esecuzione che coordina scansioni, pianificazione, trasferimenti,
/// gestione conflitti, persistenza DB e protezioni anti-perdita dati.
class SyncEngine {
  SyncEngine({
    required AmphionDatabase db,
    required LocalFs localFs,
    required RemoteFs Function(SyncPairConfig pair) remoteFactory,
    required SyncLock lock,
    Future<NetworkState> Function()? networkStateProvider,
    Future<bool> Function()? storagePermissionCheck,
    DateTime Function()? clock,
  })  : _db = db,
        _localFs = localFs,
        _remoteFactory = remoteFactory,
        _lock = lock,
        _networkStateProvider = networkStateProvider,
        _storagePermissionCheck = storagePermissionCheck,
        _clock = clock ?? DateTime.now;

  final AmphionDatabase _db;
  final LocalFs _localFs;
  final RemoteFs Function(SyncPairConfig pair) _remoteFactory;
  final SyncLock _lock;
  final Future<NetworkState> Function()? _networkStateProvider;
  final Future<bool> Function()? _storagePermissionCheck;
  final DateTime Function() _clock;

  /// Esegue una scansione completa e calcola il piano senza alcuna scrittura o
  /// eliminazione sui filesystem, registrando una run `isDryRun = true`.
  Future<SyncPlan> preview(
    SyncPairConfig pair, {
    bool baselineOnly = false,
    bool confirmMassDelete = false,
  }) async {
    final startedAt = _clock().toUtc();
    final runId = await _db.createRun(
      pairId: pair.id,
      isDryRun: true,
      startedAt: startedAt,
    );

    try {
      final remote = _remoteFactory(pair);
      final localScan = await _localFs.scan(pair.localPath, pair.filter);
      final remoteScan = await remote.scan(pair.driveFolderId, pair.filter);
      final baseEntries = await _db.getEntriesForPair(pair.id);

      final plan = computeSyncPlan(
        pair: pair,
        local: localScan,
        remote: remoteScan,
        baseEntries: baseEntries,
        baselineOnly: baselineOnly,
        confirmMassDelete: confirmMassDelete,
        now: startedAt,
      );

      final logs = <SyncLogsCompanion>[];
      for (final warning in plan.warnings) {
        logs.add(_logEntry(runId, 'warn', null, null, warning));
      }
      for (final action in plan.actions) {
        logs.add(
          _logEntry(
            runId,
            action.type == SyncActionType.collision ? 'warn' : 'info',
            action.relativePath,
            action.type.name,
            '[dry-run] ${action.reason}',
          ),
        );
      }
      await _db.insertLogs(logs);

      final status = plan.abortedKillSwitch
          ? SyncRunStatus.abortedKillSwitch
          : (plan.warnings.isNotEmpty
              ? SyncRunStatus.completedWithWarnings
              : SyncRunStatus.completed);

      await _db.finishRun(
        runId: runId,
        status: status,
        finishedAt: _clock().toUtc(),
        uploaded: plan.uploads.length,
        downloaded: plan.downloads.length,
        deleted: plan.deletionsLocal.length + plan.deletionsRemote.length,
        skipped: plan.actions
                .where((a) =>
                    a.type == SyncActionType.skip ||
                    a.type == SyncActionType.collision)
                .length +
            plan.skippedExcluded,
        conflicts: plan.conflicts.length,
        errorSummary: plan.killSwitchReason,
      );
      return plan;
    } on DriveAuthRequiredException catch (e) {
      await _db.setAccountNeedsReauth(pair.accountId, true);
      await _db.insertLog(
        runId: runId,
        level: 'error',
        message: 'Riautenticazione Google Drive richiesta: ${e.message}',
      );
      await _db.finishRun(
        runId: runId,
        status: SyncRunStatus.failed,
        finishedAt: _clock().toUtc(),
        errors: 1,
        errorSummary: e.message,
      );
      rethrow;
    } catch (e) {
      await _db.insertLog(
        runId: runId,
        level: 'error',
        message: 'Errore durante anteprima: $e',
      );
      await _db.finishRun(
        runId: runId,
        status: SyncRunStatus.failed,
        finishedAt: _clock().toUtc(),
        errors: 1,
        errorSummary: e.toString(),
      );
      rethrow;
    }
  }

  /// Esegue la sincronizzazione di [pair] acquisendo il lock esclusivo.
  Future<SyncRunSummary> run(
    SyncPairConfig pair, {
    bool dryRun = false,
    bool baselineOnly = false,
    bool confirmMassDelete = false,
    bool respectConstraints = false,
    void Function(SyncProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) {
    return _lock.withLock(pair.id, () async {
      final startedAt = _clock().toUtc();
      final runId = await _db.createRun(
        pairId: pair.id,
        isDryRun: dryRun,
        startedAt: startedAt,
      );

      var uploaded = 0;
      var downloaded = 0;
      var deleted = 0;
      var skipped = 0;
      var conflicts = 0;
      var errors = 0;
      var bytesUp = 0;
      var bytesDown = 0;
      var warningCount = 0;
      String? errorSummary;
      final logBuffer = <SyncLogsCompanion>[];

      void emitLog(String level, String? path, String? action, String message) {
        logBuffer.add(_logEntry(runId, level, path, action, message));
      }

      void emitProgress(
        String phase, {
        String? currentFile,
        int doneFiles = 0,
        int totalFiles = 0,
        bool cancelled = false,
      }) {
        onProgress?.call(
          SyncProgress(
            pairId: pair.id,
            pairName: pair.name,
            phase: phase,
            currentFile: currentFile,
            doneFiles: doneFiles,
            totalFiles: totalFiles,
            bytesUp: bytesUp,
            bytesDown: bytesDown,
            isCancelled: cancelled,
          ),
        );
      }

      Future<SyncRunSummary> finalize(
        SyncRunStatus status, {
        bool updatePair = true,
      }) async {
        await _db.insertLogs(logBuffer);
        logBuffer.clear();

        final finishedAt = _clock().toUtc();
        await _db.finishRun(
          runId: runId,
          status: status,
          finishedAt: finishedAt,
          uploaded: uploaded,
          downloaded: downloaded,
          deleted: deleted,
          skipped: skipped,
          conflicts: conflicts,
          errors: errors,
          bytesUp: bytesUp,
          bytesDown: bytesDown,
          errorSummary: errorSummary,
        );

        await _db.pruneOldRuns();

        if (updatePair && !dryRun) {
          await _db.updatePairSyncState(
            pairId: pair.id,
            lastSyncAt: finishedAt,
            lastStatus: status,
            lastError: errorSummary,
            clearLastError: errorSummary == null,
          );
        }

        return SyncRunSummary(
          runId: runId.toString(),
          pairId: pair.id,
          startedAt: startedAt,
          finishedAt: finishedAt,
          status: status,
          isDryRun: dryRun,
          uploaded: uploaded,
          downloaded: downloaded,
          deleted: deleted,
          skipped: skipped,
          conflicts: conflicts,
          errors: errors,
          bytesUp: bytesUp,
          bytesDown: bytesDown,
          errorSummary: errorSummary,
        );
      }

      try {
        // 1. Verifica vincoli di rete quando richiesta (es. background).
        if (respectConstraints &&
            pair.constraints.wifiOnly &&
            _networkStateProvider != null) {
          final network = await _networkStateProvider();
          if (network != NetworkState.wifi) {
            emitLog(
              'info',
              null,
              'skip',
              'Sincronizzazione saltata: rete ${network.name} (richiesto Wi-Fi)',
            );
            skipped++;
            return await finalize(SyncRunStatus.completed, updatePair: false);
          }
        }

        // 2. Verifica permessi storage dispositivo.
        if (_storagePermissionCheck != null) {
          final granted = await _storagePermissionCheck();
          if (!granted) {
            errors++;
            errorSummary =
                'Permesso di accesso alla memoria del dispositivo mancante.';
            emitLog('error', null, null, errorSummary);
            return await finalize(SyncRunStatus.failed);
          }
        }

        emitProgress('Scansione cartelle');
        final remote = _remoteFactory(pair);
        final localScan = await _localFs.scan(pair.localPath, pair.filter);
        final remoteScan = await remote.scan(pair.driveFolderId, pair.filter);
        final baseEntries = await _db.getEntriesForPair(pair.id);

        if (isCancelled?.call() == true) {
          emitLog('info', null, null, 'Sincronizzazione annullata dall\'utente');
          emitProgress('Annullata', cancelled: true);
          return await finalize(SyncRunStatus.cancelled);
        }

        // 3. Guardia radice assente o illeggibile (mai cancellare nulla).
        if (localScan.rootState != ReadState.present ||
            remoteScan.rootState != ReadState.present) {
          final failedPlan = computeSyncPlan(
            pair: pair,
            local: localScan,
            remote: remoteScan,
            baseEntries: baseEntries,
            baselineOnly: baselineOnly,
            confirmMassDelete: confirmMassDelete,
            now: startedAt,
          );
          for (final warning in failedPlan.warnings) {
            emitLog('error', null, null, warning);
          }
          errors++;
          errorSummary = failedPlan.warnings.isNotEmpty
              ? failedPlan.warnings.first
              : 'Cartella locale o remota non accessibile.';
          return await finalize(SyncRunStatus.failed);
        }

        final plan = computeSyncPlan(
          pair: pair,
          local: localScan,
          remote: remoteScan,
          baseEntries: baseEntries,
          baselineOnly: baselineOnly,
          confirmMassDelete: confirmMassDelete,
          now: startedAt,
        );

        for (final warning in plan.warnings) {
          warningCount++;
          emitLog('warn', null, null, warning);
        }
        skipped += plan.skippedExcluded;

        // 4. Kill switch anti-cancellazione massiva.
        if (plan.abortedKillSwitch) {
          errorSummary = plan.killSwitchReason;
          emitLog(
            'error',
            null,
            'killSwitch',
            plan.killSwitchReason ?? 'Blocco di sicurezza attivato',
          );
          return await finalize(SyncRunStatus.abortedKillSwitch);
        }

        // 5. Dry-run: registra soltanto il piano calcolato.
        if (dryRun) {
          for (final action in plan.actions) {
            emitLog(
              action.type == SyncActionType.collision ? 'warn' : 'info',
              action.relativePath,
              action.type.name,
              '[dry-run] ${action.reason}',
            );
            if (action.type == SyncActionType.skip ||
                action.type == SyncActionType.collision) {
              skipped++;
            } else if (action.type == SyncActionType.conflict) {
              conflicts++;
            }
          }
          return await finalize(
            warningCount > 0
                ? SyncRunStatus.completedWithWarnings
                : SyncRunStatus.completed,
            updatePair: false,
          );
        }

        // Costruzione indici rapidi per stato base, cartelle remote e assenze.
        final baseByKey = <String, SyncEntryRecord>{
          for (final entry in baseEntries)
            foldKey(entry.relativePath): entry,
        };
        final folderCache = <String, String>{
          '': pair.driveFolderId,
        };
        for (final entry in remoteScan.entries) {
          if (entry.isDir && !entry.trashed) {
            folderCache[normalizeRelativePath(entry.relativePath)] = entry.id;
          }
        }

        final remoteKeysPresent = <String>{
          for (final entry in remoteScan.entries)
            if (!entry.isDir && !entry.trashed) foldKey(entry.relativePath),
        };
        final localKeysPresent = <String>{
          for (final entry in localScan.entries)
            if (!entry.isDir) foldKey(entry.relativePath),
        };

        // In uploadOnly / downloadOnly memorizza le eliminazioni sul lato di
        // destinazione così il file non viene ritrasferito finché non cambia.
        if (!baselineOnly) {
          if (pair.mode == SyncMode.uploadOnly ||
              pair.mode == SyncMode.uploadThenDelete) {
            for (final base in baseEntries) {
              if (base.isDir || base.remoteDeleted) continue;
              final key = foldKey(base.relativePath);
              if (!remoteKeysPresent.contains(key)) {
                await _db.markEntryRemoteDeleted(
                  pair.id,
                  base.relativePath,
                  deleted: true,
                );
                baseByKey[key] = _copyEntryWith(base, remoteDeleted: true);
              }
            }
          } else if (pair.mode == SyncMode.downloadOnly ||
              pair.mode == SyncMode.downloadThenDelete) {
            for (final base in baseEntries) {
              if (base.isDir || base.localDeleted) continue;
              final key = foldKey(base.relativePath);
              if (!localKeysPresent.contains(key)) {
                await _db.markEntryLocalDeleted(
                  pair.id,
                  base.relativePath,
                  deleted: true,
                );
                baseByKey[key] = _copyEntryWith(base, localDeleted: true);
              }
            }
          }
        }

        // Ordinamento sicuro delle azioni.
        final recordBases = <SyncAction>[];
        final warningsAndSkips = <SyncAction>[];
        final renames = <SyncAction>[];
        final uploads = <SyncAction>[];
        final downloads = <SyncAction>[];
        final conflictActions = <SyncAction>[];
        final deleteLocals = <SyncAction>[];
        final deleteRemotes = <SyncAction>[];

        for (final action in plan.actions) {
          switch (action.type) {
            case SyncActionType.recordBase:
              recordBases.add(action);
            case SyncActionType.collision:
            case SyncActionType.skip:
              warningsAndSkips.add(action);
            case SyncActionType.renameLocal:
            case SyncActionType.renameRemote:
              renames.add(action);
            case SyncActionType.upload:
              uploads.add(action);
            case SyncActionType.download:
              downloads.add(action);
            case SyncActionType.conflict:
              conflictActions.add(action);
            case SyncActionType.deleteLocal:
              deleteLocals.add(action);
            case SyncActionType.deleteRemote:
              deleteRemotes.add(action);
          }
        }

        final ordered = <SyncAction>[
          ...recordBases,
          ...warningsAndSkips,
          ...renames,
          ...uploads,
          ...downloads,
          ...conflictActions,
          ...deleteLocals,
          ...deleteRemotes,
        ];

        final totalActions = ordered.length;
        var doneActions = 0;

        final existingOpenConflicts = await _db.getOpenConflicts(pairId: pair.id);
        final openConflictKeys = <String>{
          for (final c in existingOpenConflicts) foldKey(c.relativePath),
        };

        for (final action in ordered) {
          if (isCancelled?.call() == true) {
            emitLog(
              'info',
              null,
              null,
              'Sincronizzazione interrotta dall\'utente ($doneActions/$totalActions)',
            );
            emitProgress(
              'Annullata',
              doneFiles: doneActions,
              totalFiles: totalActions,
              cancelled: true,
            );
            return await finalize(SyncRunStatus.cancelled);
          }

          emitProgress(
            _phaseLabel(action.type),
            currentFile: action.relativePath,
            doneFiles: doneActions,
            totalFiles: totalActions,
          );

          try {
            switch (action.type) {
              case SyncActionType.recordBase:
                final localMd5 = action.localMd5 ??
                    await _safeReadLocalMd5(pair.localPath, action.relativePath);
                final now = _clock().toUtc();
                await _db.upsertEntry(
                  SyncEntryRecord(
                    pairId: pair.id,
                    relativePath: action.relativePath,
                    driveFileId: action.remoteFileId,
                    baseLocalSize: action.localSize,
                    baseLocalModifiedMs: action.localModifiedMs,
                    baseLocalMd5: localMd5,
                    baseRemoteId: action.remoteFileId,
                    baseRemoteMd5: action.remoteMd5,
                    baseRemoteVersion: action.remoteVersion,
                    baseRemoteModifiedMs: action.remoteModifiedMs,
                    lastSyncedAt: now,
                  ),
                );
                emitLog('info', action.relativePath, 'recordBase', action.reason);

              case SyncActionType.collision:
              case SyncActionType.skip:
                skipped++;
                if (action.type == SyncActionType.collision) warningCount++;
                emitLog(
                  action.type == SyncActionType.collision ? 'warn' : 'info',
                  action.relativePath,
                  action.type.name,
                  action.reason,
                );

              case SyncActionType.renameLocal:
                final target = action.targetRelativePath;
                if (target == null || target.isEmpty) {
                  warningCount++;
                  emitLog(
                    'warn',
                    action.relativePath,
                    'renameLocal',
                    'Percorso di destinazione mancante per rinomina locale',
                  );
                  break;
                }
                await _localFs.rename(pair.localPath, action.relativePath, target);
                final statOut = await _localFs.stat(pair.localPath, target);
                final oldEntry = baseByKey.remove(foldKey(action.relativePath));
                await _db.deleteEntry(pair.id, action.relativePath);
                final now = _clock().toUtc();
                await _db.upsertEntry(
                  SyncEntryRecord(
                    pairId: pair.id,
                    relativePath: target,
                    driveFileId: action.remoteFileId ?? oldEntry?.driveFileId,
                    baseLocalSize: statOut.value?.size ?? action.localSize,
                    baseLocalModifiedMs:
                        statOut.value?.modifiedMs ?? action.localModifiedMs,
                    baseLocalMd5: action.localMd5 ?? oldEntry?.baseLocalMd5,
                    baseRemoteId: action.remoteFileId ?? oldEntry?.baseRemoteId,
                    baseRemoteMd5: action.remoteMd5 ?? oldEntry?.baseRemoteMd5,
                    baseRemoteVersion:
                        action.remoteVersion ?? oldEntry?.baseRemoteVersion,
                    baseRemoteModifiedMs:
                        action.remoteModifiedMs ?? oldEntry?.baseRemoteModifiedMs,
                    lastSyncedAt: now,
                  ),
                );
                emitLog('info', target, 'renameLocal', action.reason);

              case SyncActionType.renameRemote:
                final target = action.targetRelativePath;
                final remoteId = action.remoteFileId;
                if (target == null || target.isEmpty || remoteId == null) {
                  warningCount++;
                  emitLog(
                    'warn',
                    action.relativePath,
                    'renameRemote',
                    'Parametri mancanti per rinomina remota',
                  );
                  break;
                }
                final (newParentPath, newName) = _splitParentAndName(target);
                final (oldParentPath, _) = _splitParentAndName(action.relativePath);
                final newParentId = await _ensureRemoteFolder(
                  remote,
                  newParentPath,
                  folderCache,
                );
                final oldParentId = folderCache[oldParentPath];
                final moved = await remote.renameOrMove(
                  remoteId,
                  newName: newName,
                  newParentId: newParentId,
                  oldParentId:
                      oldParentId != null && oldParentId != newParentId
                          ? oldParentId
                          : null,
                );
                final oldEntry = baseByKey.remove(foldKey(action.relativePath));
                await _db.deleteEntry(pair.id, action.relativePath);
                await _db.upsertEntry(
                  SyncEntryRecord(
                    pairId: pair.id,
                    relativePath: target,
                    driveFileId: moved.id,
                    baseLocalSize: action.localSize ?? oldEntry?.baseLocalSize,
                    baseLocalModifiedMs:
                        action.localModifiedMs ?? oldEntry?.baseLocalModifiedMs,
                    baseLocalMd5: action.localMd5 ?? oldEntry?.baseLocalMd5,
                    baseRemoteId: moved.id,
                    baseRemoteMd5: moved.md5,
                    baseRemoteVersion: moved.version,
                    baseRemoteModifiedMs: moved.modifiedMs,
                    lastSyncedAt: _clock().toUtc(),
                  ),
                );
                emitLog('info', target, 'renameRemote', action.reason);

              case SyncActionType.upload:
                final preStat = await _localFs.stat(
                  pair.localPath,
                  action.relativePath,
                );
                if (preStat.isAbsent) {
                  warningCount++;
                  emitLog(
                    'warn',
                    action.relativePath,
                    'upload',
                    'File locale scomparso prima dell\'upload: saltato',
                  );
                  skipped++;
                  break;
                }
                if (preStat.isUnknown || preStat.value == null) {
                  throw LocalFsException(
                    preStat.error ?? 'Impossibile leggere ${action.relativePath}',
                  );
                }

                final localMeta = preStat.value!;
                final preMd5 = await _localFs.readMd5(
                  pair.localPath,
                  action.relativePath,
                );

                final (parentRel, fileName) =
                    _splitParentAndName(action.relativePath);
                final parentId = await _ensureRemoteFolder(
                  remote,
                  parentRel,
                  folderCache,
                );

                var lastSent = 0;
                final remoteResult = await remote.uploadFile(
                  parentId: parentId,
                  name: fileName,
                  totalSize: localMeta.size,
                  openFromOffset: (offset) => _openFromOffset(
                    _localFs.openRead(pair.localPath, action.relativePath),
                    offset,
                  ),
                  existingFileId: action.remoteFileId,
                  modifiedTime: DateTime.fromMillisecondsSinceEpoch(
                    localMeta.modifiedMs,
                    isUtc: true,
                  ),
                  onProgress: (sent, _) {
                    if (sent > lastSent) {
                      bytesUp += (sent - lastSent);
                      lastSent = sent;
                    }
                  },
                  isCancelled: isCancelled,
                );
                if (lastSent == 0 && localMeta.size > 0) {
                  bytesUp += localMeta.size;
                }
                uploaded++;

                final now = _clock().toUtc();
                if (pair.mode == SyncMode.uploadThenDelete) {
                  // Ri-verifica rigorosa di stat e MD5 prima di eliminare:
                  // nessuna modifica concorrente può andare persa.
                  final postStat = await _localFs.stat(
                    pair.localPath,
                    action.relativePath,
                  );
                  final unchanged = postStat.isPresent &&
                      postStat.value != null &&
                      postStat.value!.size == localMeta.size &&
                      postStat.value!.modifiedMs == localMeta.modifiedMs;
                  final postMd5 = unchanged
                      ? await _localFs.readMd5(pair.localPath, action.relativePath)
                      : null;
                  final md5Matches = postMd5 != null &&
                      postMd5.toLowerCase() == preMd5.toLowerCase() &&
                      (remoteResult.md5 == null ||
                          remoteResult.md5!.isEmpty ||
                          remoteResult.md5!.toLowerCase() ==
                              preMd5.toLowerCase());

                  if (unchanged && md5Matches) {
                    if (pair.constraints.useLocalTrash) {
                      await _localFs.moveToTrash(
                        pair.localPath,
                        action.relativePath,
                        now,
                      );
                    } else {
                      await _localFs.deleteFile(
                        pair.localPath,
                        action.relativePath,
                      );
                    }
                    deleted++;
                    await _db.upsertEntry(
                      SyncEntryRecord(
                        pairId: pair.id,
                        relativePath: action.relativePath,
                        driveFileId: remoteResult.id,
                        baseLocalSize: localMeta.size,
                        baseLocalModifiedMs: localMeta.modifiedMs,
                        baseLocalMd5: preMd5,
                        baseRemoteId: remoteResult.id,
                        baseRemoteMd5: remoteResult.md5,
                        baseRemoteVersion: remoteResult.version,
                        baseRemoteModifiedMs: remoteResult.modifiedMs,
                        localDeleted: true,
                        lastSyncedAt: now,
                      ),
                    );
                    emitLog(
                      'info',
                      action.relativePath,
                      'upload',
                      'Caricato e rimosso localmente dopo verifica MD5',
                    );
                  } else {
                    warningCount++;
                    await _db.upsertEntry(
                      SyncEntryRecord(
                        pairId: pair.id,
                        relativePath: action.relativePath,
                        driveFileId: remoteResult.id,
                        baseLocalSize: localMeta.size,
                        baseLocalModifiedMs: localMeta.modifiedMs,
                        baseLocalMd5: preMd5,
                        baseRemoteId: remoteResult.id,
                        baseRemoteMd5: remoteResult.md5,
                        baseRemoteVersion: remoteResult.version,
                        baseRemoteModifiedMs: remoteResult.modifiedMs,
                        lastSyncedAt: now,
                      ),
                    );
                    emitLog(
                      'warn',
                      action.relativePath,
                      'upload',
                      'File locale modificato durante l\'upload: eliminazione annullata',
                    );
                  }
                } else {
                  await _db.upsertEntry(
                    SyncEntryRecord(
                      pairId: pair.id,
                      relativePath: action.relativePath,
                      driveFileId: remoteResult.id,
                      baseLocalSize: localMeta.size,
                      baseLocalModifiedMs: localMeta.modifiedMs,
                      baseLocalMd5: preMd5,
                      baseRemoteId: remoteResult.id,
                      baseRemoteMd5: remoteResult.md5,
                      baseRemoteVersion: remoteResult.version,
                      baseRemoteModifiedMs: remoteResult.modifiedMs,
                      lastSyncedAt: now,
                    ),
                  );
                  emitLog('info', action.relativePath, 'upload', action.reason);
                }

              case SyncActionType.download:
                final remoteId = action.remoteFileId;
                if (remoteId == null || remoteId.isEmpty) {
                  throw StateError(
                    'ID file remoto mancante per ${action.relativePath}',
                  );
                }
                final partTag =
                    '$remoteId:${action.remoteVersion ?? 0}:${action.remoteMd5 ?? ''}';
                final stream = await remote.openDownload(remoteId);
                final written = await _localFs.writeStream(
                  pair.localPath,
                  action.relativePath,
                  stream,
                  expectedMd5: action.remoteMd5,
                  modifiedMs: action.remoteModifiedMs,
                  partTag: partTag,
                );
                bytesDown += written.size;
                downloaded++;

                final now = _clock().toUtc();
                if (pair.mode == SyncMode.downloadThenDelete) {
                  // Ri-verifica metadati remoti prima di cestinare: evita di
                  // cancellare modifiche concorrenti avvenute durante il download.
                  final latest = await remote.getFile(remoteId);
                  final matches = latest != null &&
                      !latest.trashed &&
                      latest.canTrash &&
                      _remoteUnchanged(action, latest);

                  if (matches) {
                    await remote.trashFile(remoteId);
                    deleted++;
                    await _db.upsertEntry(
                      SyncEntryRecord(
                        pairId: pair.id,
                        relativePath: action.relativePath,
                        driveFileId: remoteId,
                        baseLocalSize: written.size,
                        baseLocalModifiedMs: written.modifiedMs,
                        baseLocalMd5: written.md5,
                        baseRemoteId: remoteId,
                        baseRemoteMd5: action.remoteMd5,
                        baseRemoteVersion: action.remoteVersion,
                        baseRemoteModifiedMs: action.remoteModifiedMs,
                        remoteDeleted: true,
                        lastSyncedAt: now,
                      ),
                    );
                    emitLog(
                      'info',
                      action.relativePath,
                      'download',
                      'Scaricato e cestinato su Drive dopo verifica metadati',
                    );
                  } else {
                    warningCount++;
                    await _db.upsertEntry(
                      SyncEntryRecord(
                        pairId: pair.id,
                        relativePath: action.relativePath,
                        driveFileId: remoteId,
                        baseLocalSize: written.size,
                        baseLocalModifiedMs: written.modifiedMs,
                        baseLocalMd5: written.md5,
                        baseRemoteId: remoteId,
                        baseRemoteMd5: action.remoteMd5,
                        baseRemoteVersion: action.remoteVersion,
                        baseRemoteModifiedMs: action.remoteModifiedMs,
                        lastSyncedAt: now,
                      ),
                    );
                    emitLog(
                      'warn',
                      action.relativePath,
                      'download',
                      latest == null
                          ? 'File remoto scomparso durante il download: nessun cestino'
                          : (!latest.canTrash
                              ? 'Permessi insufficienti per cestinare il file remoto'
                              : 'File remoto modificato durante il download: eliminazione annullata'),
                    );
                  }
                } else {
                  await _db.upsertEntry(
                    SyncEntryRecord(
                      pairId: pair.id,
                      relativePath: action.relativePath,
                      driveFileId: remoteId,
                      baseLocalSize: written.size,
                      baseLocalModifiedMs: written.modifiedMs,
                      baseLocalMd5: written.md5,
                      baseRemoteId: remoteId,
                      baseRemoteMd5: action.remoteMd5,
                      baseRemoteVersion: action.remoteVersion,
                      baseRemoteModifiedMs: action.remoteModifiedMs,
                      lastSyncedAt: now,
                    ),
                  );
                  emitLog('info', action.relativePath, 'download', action.reason);
                }

              case SyncActionType.conflict:
                conflicts++;
                final key = foldKey(action.relativePath);
                if (!openConflictKeys.contains(key)) {
                  openConflictKeys.add(key);
                  final localMd5 = action.localMd5 ??
                      await _safeReadLocalMd5(
                        pair.localPath,
                        action.relativePath,
                      );
                  await _db.insertConflict(
                    pairId: pair.id,
                    relativePath: action.relativePath,
                    localSize: action.localSize,
                    localModifiedMs: action.localModifiedMs,
                    localMd5: localMd5,
                    remoteFileId: action.remoteFileId,
                    remoteSize: action.remoteSize,
                    remoteModifiedMs: action.remoteModifiedMs,
                    remoteMd5: action.remoteMd5,
                    createdAt: _clock().toUtc(),
                  );
                }
                emitLog('warn', action.relativePath, 'conflict', action.reason);

              case SyncActionType.deleteLocal:
                final now = _clock().toUtc();
                if (pair.constraints.useLocalTrash) {
                  await _localFs.moveToTrash(
                    pair.localPath,
                    action.relativePath,
                    now,
                  );
                } else {
                  await _localFs.deleteFile(pair.localPath, action.relativePath);
                }
                deleted++;
                final existing = baseByKey[foldKey(action.relativePath)];
                if (existing != null) {
                  await _db.markEntryLocalDeleted(
                    pair.id,
                    existing.relativePath,
                    deleted: true,
                  );
                } else {
                  await _db.upsertEntry(
                    SyncEntryRecord(
                      pairId: pair.id,
                      relativePath: action.relativePath,
                      driveFileId: action.remoteFileId,
                      baseLocalSize: action.localSize,
                      baseLocalModifiedMs: action.localModifiedMs,
                      baseLocalMd5: action.localMd5,
                      localDeleted: true,
                      lastSyncedAt: now,
                    ),
                  );
                }
                emitLog('info', action.relativePath, 'deleteLocal', action.reason);

              case SyncActionType.deleteRemote:
                final remoteId = action.remoteFileId;
                if (!action.canTrashRemote ||
                    remoteId == null ||
                    remoteId.isEmpty) {
                  warningCount++;
                  skipped++;
                  emitLog(
                    'warn',
                    action.relativePath,
                    'deleteRemote',
                    'Cestino remoto saltato: permessi insufficienti o ID mancante',
                  );
                  break;
                }
                await remote.trashFile(remoteId);
                deleted++;
                final existing = baseByKey[foldKey(action.relativePath)];
                if (existing != null) {
                  await _db.markEntryRemoteDeleted(
                    pair.id,
                    existing.relativePath,
                    deleted: true,
                  );
                } else {
                  await _db.upsertEntry(
                    SyncEntryRecord(
                      pairId: pair.id,
                      relativePath: action.relativePath,
                      driveFileId: remoteId,
                      baseRemoteId: remoteId,
                      baseRemoteMd5: action.remoteMd5,
                      baseRemoteVersion: action.remoteVersion,
                      baseRemoteModifiedMs: action.remoteModifiedMs,
                      remoteDeleted: true,
                      lastSyncedAt: _clock().toUtc(),
                    ),
                  );
                }
                emitLog('info', action.relativePath, 'deleteRemote', action.reason);
            }
          } on DriveAuthRequiredException {
            rethrow;
          } catch (e) {
            errors++;
            errorSummary ??= '${action.relativePath}: $e';
            emitLog('error', action.relativePath, action.type.name, e.toString());
          } finally {
            doneActions++;
          }
        }

        // Pulizia cestino locale scaduto.
        if (pair.constraints.useLocalTrash) {
          try {
            final cleaned = await _localFs.cleanTrash(
              pair.localPath,
              pair.constraints.trashRetentionDays,
              _clock().toUtc(),
            );
            if (cleaned > 0) {
              emitLog(
                'info',
                '.amphion-trash',
                'cleanTrash',
                'Rimossi $cleaned file scaduti dal cestino locale',
              );
            }
          } catch (e) {
            warningCount++;
            emitLog(
              'warn',
              '.amphion-trash',
              'cleanTrash',
              'Pulizia cestino locale fallita: $e',
            );
          }
        }

        emitProgress(
          'Completata',
          doneFiles: totalActions,
          totalFiles: totalActions,
        );

        final SyncRunStatus status;
        if (errors > 0 && uploaded == 0 && downloaded == 0 && deleted == 0) {
          status = SyncRunStatus.failed;
        } else if (errors > 0 || warningCount > 0 || conflicts > 0) {
          status = SyncRunStatus.completedWithWarnings;
        } else {
          status = SyncRunStatus.completed;
        }
        return await finalize(status);
      } on DriveAuthRequiredException catch (e) {
        await _db.setAccountNeedsReauth(pair.accountId, true);
        errors++;
        errorSummary = 'Riautenticazione Google Drive richiesta: ${e.message}';
        emitLog('error', null, 'auth', errorSummary);
        return finalize(SyncRunStatus.failed);
      } catch (e) {
        errors++;
        errorSummary = e.toString();
        emitLog('error', null, null, 'Errore imprevisto: $e');
        return finalize(SyncRunStatus.failed);
      }
    });
  }

  /// Risolve manualmente un conflitto registrato (`local`, `remote`, `both`).
  ///
  /// Prima di eseguire qualsiasi scrittura o eliminazione verifica che né il
  /// file locale né quello remoto siano cambiati rispetto allo snapshot salvato
  /// nel conflitto (protezione stale).
  Future<void> resolveConflict(
    SyncConflictItem conflict,
    SyncPairConfig pair,
    String choice,
  ) {
    if (choice != 'local' && choice != 'remote' && choice != 'both') {
      throw ArgumentError.value(
        choice,
        'choice',
        'Scelta non valida: usare "local", "remote" o "both".',
      );
    }

    return _lock.withLock(pair.id, () async {
      final remote = _remoteFactory(pair);
      final localStat = await _localFs.stat(
        pair.localPath,
        conflict.relativePath,
      );
      if (localStat.isUnknown) {
        throw StateError(
          'Impossibile verificare il file locale: ${localStat.error}',
        );
      }

      String? currentLocalMd5;
      if (localStat.isPresent) {
        currentLocalMd5 = await _localFs.readMd5(
          pair.localPath,
          conflict.relativePath,
        );
      }

      // Verifica stale sul lato locale.
      if (conflict.localMd5 != null && conflict.localMd5!.isNotEmpty) {
        if (localStat.isAbsent ||
            currentLocalMd5 == null ||
            currentLocalMd5.toLowerCase() != conflict.localMd5!.toLowerCase()) {
          throw StateError(
            'Conflitto obsoleto: il file locale "${conflict.relativePath}" è cambiato.',
          );
        }
      }

      // Verifica stale sul lato remoto.
      final remoteId = conflict.remoteFileId;
      final remoteEntry = (remoteId != null && remoteId.isNotEmpty)
          ? await remote.getFile(remoteId)
          : null;

      if (conflict.remoteMd5 != null && conflict.remoteMd5!.isNotEmpty) {
        if (remoteEntry == null ||
            remoteEntry.md5 == null ||
            remoteEntry.md5!.toLowerCase() !=
                conflict.remoteMd5!.toLowerCase()) {
          throw StateError(
            'Conflitto obsoleto: il file remoto "${conflict.relativePath}" è cambiato.',
          );
        }
      }

      final now = _clock().toUtc();
      final folderCache = <String, String>{'': pair.driveFolderId};

      switch (choice) {
        case 'local':
          if (localStat.isPresent && localStat.value != null) {
            final (parentRel, fileName) =
                _splitParentAndName(conflict.relativePath);
            final parentId = await _ensureRemoteFolder(
              remote,
              parentRel,
              folderCache,
            );
            final uploaded = await remote.uploadFile(
              parentId: parentId,
              name: fileName,
              totalSize: localStat.value!.size,
              openFromOffset: (offset) => _openFromOffset(
                _localFs.openRead(pair.localPath, conflict.relativePath),
                offset,
              ),
              existingFileId: remoteEntry?.id,
              modifiedTime: DateTime.fromMillisecondsSinceEpoch(
                localStat.value!.modifiedMs,
                isUtc: true,
              ),
            );
            await _db.upsertEntry(
              SyncEntryRecord(
                pairId: pair.id,
                relativePath: conflict.relativePath,
                driveFileId: uploaded.id,
                baseLocalSize: localStat.value!.size,
                baseLocalModifiedMs: localStat.value!.modifiedMs,
                baseLocalMd5: currentLocalMd5,
                baseRemoteId: uploaded.id,
                baseRemoteMd5: uploaded.md5,
                baseRemoteVersion: uploaded.version,
                baseRemoteModifiedMs: uploaded.modifiedMs,
                lastSyncedAt: now,
              ),
            );
          } else if (remoteEntry != null && remoteEntry.canTrash) {
            await remote.trashFile(remoteEntry.id);
            await _db.markEntryRemoteDeleted(
              pair.id,
              conflict.relativePath,
              deleted: true,
            );
          }

        case 'remote':
          if (remoteEntry != null) {
            final stream = await remote.openDownload(remoteEntry.id);
            final written = await _localFs.writeStream(
              pair.localPath,
              conflict.relativePath,
              stream,
              expectedMd5: remoteEntry.md5,
              modifiedMs: remoteEntry.modifiedMs,
              partTag:
                  '${remoteEntry.id}:${remoteEntry.version ?? 0}:${remoteEntry.md5 ?? ''}',
            );
            await _db.upsertEntry(
              SyncEntryRecord(
                pairId: pair.id,
                relativePath: conflict.relativePath,
                driveFileId: remoteEntry.id,
                baseLocalSize: written.size,
                baseLocalModifiedMs: written.modifiedMs,
                baseLocalMd5: written.md5,
                baseRemoteId: remoteEntry.id,
                baseRemoteMd5: remoteEntry.md5,
                baseRemoteVersion: remoteEntry.version,
                baseRemoteModifiedMs: remoteEntry.modifiedMs,
                lastSyncedAt: now,
              ),
            );
          } else if (localStat.isPresent) {
            if (pair.constraints.useLocalTrash) {
              await _localFs.moveToTrash(
                pair.localPath,
                conflict.relativePath,
                now,
              );
            } else {
              await _localFs.deleteFile(pair.localPath, conflict.relativePath);
            }
            await _db.markEntryLocalDeleted(
              pair.id,
              conflict.relativePath,
              deleted: true,
            );
          }

        case 'both':
          if (localStat.isPresent && localStat.value != null) {
            final renamedRel = conflictRenamePath(conflict.relativePath, now);
            await _localFs.rename(
              pair.localPath,
              conflict.relativePath,
              renamedRel,
            );
            final (renamedParent, renamedName) =
                _splitParentAndName(renamedRel);
            final renamedParentId = await _ensureRemoteFolder(
              remote,
              renamedParent,
              folderCache,
            );
            final uploadedCopy = await remote.uploadFile(
              parentId: renamedParentId,
              name: renamedName,
              totalSize: localStat.value!.size,
              openFromOffset: (offset) => _openFromOffset(
                _localFs.openRead(pair.localPath, renamedRel),
                offset,
              ),
              modifiedTime: DateTime.fromMillisecondsSinceEpoch(
                localStat.value!.modifiedMs,
                isUtc: true,
              ),
            );
            await _db.upsertEntry(
              SyncEntryRecord(
                pairId: pair.id,
                relativePath: renamedRel,
                driveFileId: uploadedCopy.id,
                baseLocalSize: localStat.value!.size,
                baseLocalModifiedMs: localStat.value!.modifiedMs,
                baseLocalMd5: currentLocalMd5,
                baseRemoteId: uploadedCopy.id,
                baseRemoteMd5: uploadedCopy.md5,
                baseRemoteVersion: uploadedCopy.version,
                baseRemoteModifiedMs: uploadedCopy.modifiedMs,
                lastSyncedAt: now,
              ),
            );
          }
          if (remoteEntry != null) {
            final stream = await remote.openDownload(remoteEntry.id);
            final written = await _localFs.writeStream(
              pair.localPath,
              conflict.relativePath,
              stream,
              expectedMd5: remoteEntry.md5,
              modifiedMs: remoteEntry.modifiedMs,
              partTag:
                  '${remoteEntry.id}:${remoteEntry.version ?? 0}:${remoteEntry.md5 ?? ''}',
            );
            await _db.upsertEntry(
              SyncEntryRecord(
                pairId: pair.id,
                relativePath: conflict.relativePath,
                driveFileId: remoteEntry.id,
                baseLocalSize: written.size,
                baseLocalModifiedMs: written.modifiedMs,
                baseLocalMd5: written.md5,
                baseRemoteId: remoteEntry.id,
                baseRemoteMd5: remoteEntry.md5,
                baseRemoteVersion: remoteEntry.version,
                baseRemoteModifiedMs: remoteEntry.modifiedMs,
                lastSyncedAt: now,
              ),
            );
          }
      }

      final parsedId = int.tryParse(conflict.id);
      if (parsedId != null) {
        await _db.resolveConflict(parsedId, status: 'resolved');
      }
    });
  }

  Future<String> _ensureRemoteFolder(
    RemoteFs remote,
    String folderRelPath,
    Map<String, String> cache,
  ) async {
    final normalized = normalizeRelativePath(folderRelPath);
    if (normalized.isEmpty) return cache['']!;
    final cached = cache[normalized];
    if (cached != null && cached.isNotEmpty) return cached;

    final segments = normalized.split('/');
    var currentRel = '';
    var parentId = cache['']!;
    for (final segment in segments) {
      currentRel = currentRel.isEmpty ? segment : '$currentRel/$segment';
      final existingId = cache[currentRel];
      if (existingId != null && existingId.isNotEmpty) {
        parentId = existingId;
        continue;
      }
      final created = await remote.createFolder(parentId, segment);
      cache[currentRel] = created.id;
      parentId = created.id;
    }
    return parentId;
  }

  Future<String?> _safeReadLocalMd5(
    String rootPath,
    String relativePath,
  ) async {
    try {
      return await _localFs.readMd5(rootPath, relativePath);
    } catch (_) {
      return null;
    }
  }

  static (String parentRel, String fileName) _splitParentAndName(
    String relativePath,
  ) {
    final normalized = normalizeRelativePath(relativePath);
    final idx = normalized.lastIndexOf('/');
    if (idx == -1) return ('', normalized);
    return (normalized.substring(0, idx), normalized.substring(idx + 1));
  }

  static bool _remoteUnchanged(SyncAction planned, RemoteEntry latest) {
    if (planned.remoteMd5 != null && planned.remoteMd5!.isNotEmpty) {
      if (latest.md5 == null ||
          latest.md5!.toLowerCase() != planned.remoteMd5!.toLowerCase()) {
        return false;
      }
    }
    if (planned.remoteVersion != null &&
        latest.version != null &&
        latest.version != planned.remoteVersion) {
      return false;
    }
    if (planned.remoteModifiedMs != null &&
        latest.modifiedMs != planned.remoteModifiedMs) {
      return false;
    }
    return true;
  }

  static Stream<List<int>> _openFromOffset(
    Stream<List<int>> source,
    int offset,
  ) async* {
    if (offset <= 0) {
      yield* source;
      return;
    }
    var remaining = offset;
    await for (final chunk in source) {
      if (remaining <= 0) {
        yield chunk;
      } else if (remaining >= chunk.length) {
        remaining -= chunk.length;
      } else {
        yield chunk.sublist(remaining);
        remaining = 0;
      }
    }
  }

  static SyncEntryRecord _copyEntryWith(
    SyncEntryRecord entry, {
    bool? localDeleted,
    bool? remoteDeleted,
  }) =>
      SyncEntryRecord(
        pairId: entry.pairId,
        relativePath: entry.relativePath,
        driveFileId: entry.driveFileId,
        isDir: entry.isDir,
        baseLocalSize: entry.baseLocalSize,
        baseLocalModifiedMs: entry.baseLocalModifiedMs,
        baseLocalMd5: entry.baseLocalMd5,
        baseRemoteId: entry.baseRemoteId,
        baseRemoteMd5: entry.baseRemoteMd5,
        baseRemoteVersion: entry.baseRemoteVersion,
        baseRemoteModifiedMs: entry.baseRemoteModifiedMs,
        localDeleted: localDeleted ?? entry.localDeleted,
        remoteDeleted: remoteDeleted ?? entry.remoteDeleted,
        lastSyncedAt: entry.lastSyncedAt,
      );

  static SyncLogsCompanion _logEntry(
    int runId,
    String level,
    String? path,
    String? action,
    String message,
  ) =>
      SyncLogsCompanion.insert(
        runId: runId,
        level: level,
        path: Value(path),
        action: Value(action),
        message: message,
        createdAt: DateTime.now().toUtc(),
      );

  static String _phaseLabel(SyncActionType type) => switch (type) {
        SyncActionType.recordBase => 'Registrazione base',
        SyncActionType.upload => 'Caricamento',
        SyncActionType.download => 'Scaricamento',
        SyncActionType.deleteLocal => 'Rimozione locale',
        SyncActionType.deleteRemote => 'Rimozione su Drive',
        SyncActionType.renameLocal => 'Rinomina locale',
        SyncActionType.renameRemote => 'Rinomina su Drive',
        SyncActionType.conflict => 'Conflitto',
        SyncActionType.skip => 'Saltato',
        SyncActionType.collision => 'Collisione',
      };
}
