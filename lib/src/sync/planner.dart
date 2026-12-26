import '../core/filters.dart';
import '../core/models.dart';
import '../core/path_utils.dart';
import '../core/result.dart';

/// Tolleranza sui timestamp per evitare falsi aggiornamenti su FAT32/exFAT.
const int fat32TimestampToleranceMs = 2000;

/// Calcola il piano di sincronizzazione a 3 vie in modo puro (senza I/O).
///
/// Confronta [local], [remote] e lo stato base [baseEntries] applicando:
/// - protezione a tre stati sulle radici (`present`/`absent`/`unknown`);
/// - esclusione rigorosa di filtri, `.nomedia`, `.amphion-*` e Google Docs;
/// - isolamento delle collisioni remote (duplicati e case-insensitive);
/// - correlazione rename/spostamento per `driveFileId`;
/// - confronto MD5 o dimensione + tolleranza FAT32 (no echo);
/// - tutte le 7 modalità di sincronizzazione e il kill switch sulle cancellazioni.
SyncPlan computeSyncPlan({
  required SyncPairConfig pair,
  required LocalScanResult local,
  required RemoteScanResult remote,
  required List<SyncEntryRecord> baseEntries,
  bool baselineOnly = false,
  bool confirmMassDelete = false,
  DateTime? now,
}) {
  final warnings = <String>[
    ...local.warnings,
    ...remote.warnings,
  ];

  // 1. Guardia a tre stati sulle radici: mai pianificare eliminazioni se una
  // delle due cartelle non è confermata presente e leggibile.
  if (local.rootState != ReadState.present ||
      remote.rootState != ReadState.present) {
    if (local.rootState != ReadState.present) {
      final detail = local.error != null ? ' (${local.error})' : '';
      warnings.add(
        'Sincronizzazione interrotta: cartella locale in stato '
        '${local.rootState.name}$detail.',
      );
    }
    if (remote.rootState != ReadState.present) {
      final detail = remote.error != null ? ' (${remote.error})' : '';
      warnings.add(
        'Sincronizzazione interrotta: cartella Google Drive in stato '
        '${remote.rootState.name}$detail.',
      );
    }
    return SyncPlan(actions: const [], warnings: warnings);
  }

  final timestamp = (now ?? DateTime.now()).toUtc();
  final filter = PathFilter(pair.filter);
  final actions = <SyncAction>[];
  var skippedExcluded = 0;

  final excludedFoldKeys = local.excludedPaths
      .map(normalizeRelativePath)
      .where((p) => p.isNotEmpty)
      .map(foldKey)
      .toSet();

  bool isUnderExplicitExclusion(String normalizedPath) {
    if (excludedFoldKeys.isEmpty) return false;
    final key = foldKey(normalizedPath);
    if (excludedFoldKeys.contains(key)) return true;
    final segments = key.split('/');
    var prefix = '';
    for (var i = 0; i < segments.length - 1; i++) {
      prefix = i == 0 ? segments[i] : '$prefix/${segments[i]}';
      if (excludedFoldKeys.contains(prefix)) return true;
    }
    return false;
  }

  // 2. Collisioni segnalate dalla scansione remota.
  final collisionFoldKeys = <String>{};
  for (final rawCollision in remote.collisions) {
    final normalized = normalizeRelativePath(rawCollision);
    if (normalized.isEmpty) continue;
    final key = foldKey(normalized);
    if (!collisionFoldKeys.add(key)) continue;
    actions.add(
      SyncAction(
        type: SyncActionType.collision,
        relativePath: normalized,
        reason:
            'Collisione remota (file duplicati o differenza solo maiuscole/minuscole)',
      ),
    );
  }

  // Indicizzazione dei file locali (escludendo cartelle e voci filtrate).
  final localByKey = <String, LocalEntry>{};
  final localPathByKey = <String, String>{};
  for (final entry in local.entries) {
    if (entry.isDir) continue;
    final normalized = normalizeRelativePath(entry.relativePath);
    if (normalized.isEmpty) continue;
    final key = foldKey(normalized);

    if (collisionFoldKeys.contains(key)) {
      continue;
    }

    final excluded = isUnderExplicitExclusion(normalized) ||
        filter.isExcluded(
          normalized,
          isDir: false,
          sizeBytes: entry.size,
          nomediaDirs: local.nomediaDirs,
        );
    if (excluded) {
      skippedExcluded++;
      continue;
    }
    localByKey[key] = entry;
    localPathByKey[key] = normalized;
  }

  // Indicizzazione dei file remoti (rileva anche eventuali collisioni case-insensitive).
  final remoteByKey = <String, RemoteEntry>{};
  final remotePathByKey = <String, String>{};
  for (final entry in remote.entries) {
    if (entry.isDir || entry.trashed) continue;
    final normalized = normalizeRelativePath(entry.relativePath);
    if (normalized.isEmpty) continue;
    final key = foldKey(normalized);

    if (collisionFoldKeys.contains(key)) {
      continue;
    }
    if (remoteByKey.containsKey(key)) {
      collisionFoldKeys.add(key);
      localByKey.remove(key);
      localPathByKey.remove(key);
      remoteByKey.remove(key);
      remotePathByKey.remove(key);
      actions.add(
        SyncAction(
          type: SyncActionType.collision,
          relativePath: normalized,
          remoteFileId: entry.id,
          reason:
              'Collisione remota rilevata sul percorso (duplicato o maiuscole/minuscole)',
        ),
      );
      continue;
    }

    final excluded = isUnderExplicitExclusion(normalized) ||
        filter.isExcluded(
          normalized,
          isDir: false,
          sizeBytes: entry.size,
          mimeType: entry.mimeType,
          nomediaDirs: local.nomediaDirs,
        );
    if (excluded) {
      skippedExcluded++;
      continue;
    }
    remoteByKey[key] = entry;
    remotePathByKey[key] = normalized;
  }

  // Indicizzazione dello stato base (non cancella mai voci escluse dai filtri).
  final baseByKey = <String, SyncEntryRecord>{};
  final basePathByKey = <String, String>{};
  for (final entry in baseEntries) {
    if (entry.isDir) continue;
    final normalized = normalizeRelativePath(entry.relativePath);
    if (normalized.isEmpty) continue;
    final key = foldKey(normalized);

    if (collisionFoldKeys.contains(key)) {
      continue;
    }

    final excluded = isUnderExplicitExclusion(normalized) ||
        filter.isExcluded(
          normalized,
          isDir: false,
          nomediaDirs: local.nomediaDirs,
        );
    if (excluded) {
      skippedExcluded++;
      continue;
    }
    baseByKey[key] = entry;
    basePathByKey[key] = normalized;
  }

  // 3. Modalità baselineOnly ("Assume identical"): registra la base senza trasferire.
  if (baselineOnly) {
    final commonKeys = localByKey.keys
        .where((k) => remoteByKey.containsKey(k))
        .toList()
      ..sort();
    for (final key in commonKeys) {
      final loc = localByKey[key]!;
      final rem = remoteByKey[key]!;
      final path = localPathByKey[key]!;
      actions.add(
        SyncAction(
          type: SyncActionType.recordBase,
          relativePath: path,
          reason: 'Registrazione stato base iniziale (assume identical)',
          localSize: loc.size,
          localModifiedMs: loc.modifiedMs,
          localMd5: loc.md5,
          remoteFileId: rem.id,
          remoteSize: rem.size,
          remoteModifiedMs: rem.modifiedMs,
          remoteMd5: rem.md5,
          remoteVersion: rem.version,
          canTrashRemote: rem.canTrash,
        ),
      );
    }
    return SyncPlan(
      actions: actions,
      warnings: warnings,
      skippedExcluded: skippedExcluded,
    );
  }

  // 4. Correlazione rename/spostamento remoto tramite driveFileId / baseRemoteId.
  final remoteKeyById = <String, String>{};
  for (final entry in remoteByKey.entries) {
    if (entry.value.id.isNotEmpty) {
      remoteKeyById[entry.value.id] = entry.key;
    }
  }

  final handledKeys = <String>{};
  final baseKeysSorted = baseByKey.keys.toList()..sort();
  for (final oldKey in baseKeysSorted) {
    if (remoteByKey.containsKey(oldKey)) continue;
    final base = baseByKey[oldKey]!;
    final remoteId = (base.driveFileId != null && base.driveFileId!.isNotEmpty)
        ? base.driveFileId
        : (base.baseRemoteId != null && base.baseRemoteId!.isNotEmpty
            ? base.baseRemoteId
            : null);
    if (remoteId == null) continue;

    final newKey = remoteKeyById[remoteId];
    if (newKey == null || newKey == oldKey) continue;
    if (handledKeys.contains(newKey)) continue;
    // Se il nuovo percorso esiste già localmente o nella base è una situazione
    // ambigua: lasciamo la valutazione puntuale ai passaggi normali.
    if (localByKey.containsKey(newKey) || baseByKey.containsKey(newKey)) {
      continue;
    }

    final oldPath = basePathByKey[oldKey]!;
    final newPath = remotePathByKey[newKey]!;
    final loc = localByKey[oldKey];
    final rem = remoteByKey[newKey]!;

    handledKeys.add(oldKey);
    handledKeys.add(newKey);

    if (loc == null) {
      // Assente localmente: evita download/delete ridondanti nella fase rename.
      if (pair.mode == SyncMode.twoWay ||
          pair.mode == SyncMode.downloadOnly ||
          pair.mode == SyncMode.downloadMirror) {
        actions.add(
          SyncAction(
            type: SyncActionType.download,
            relativePath: newPath,
            reason: 'File spostato su Drive ($oldPath → $newPath)',
            remoteFileId: rem.id,
            remoteSize: rem.size,
            remoteModifiedMs: rem.modifiedMs,
            remoteMd5: rem.md5,
            remoteVersion: rem.version,
            canTrashRemote: rem.canTrash,
          ),
        );
      } else {
        actions.add(
          SyncAction(
            type: SyncActionType.skip,
            relativePath: newPath,
            reason: 'Spostamento remoto ignorato dalla modalità ${pair.mode.label}',
            remoteFileId: rem.id,
            remoteSize: rem.size,
            remoteModifiedMs: rem.modifiedMs,
            remoteMd5: rem.md5,
            remoteVersion: rem.version,
            canTrashRemote: rem.canTrash,
          ),
        );
      }
      continue;
    }

    final localChanged = !_localMatchesBase(loc, base);
    if (!localChanged) {
      if (pair.mode == SyncMode.twoWay ||
          pair.mode == SyncMode.downloadMirror ||
          pair.mode == SyncMode.downloadOnly) {
        actions.add(
          SyncAction(
            type: SyncActionType.renameLocal,
            relativePath: oldPath,
            targetRelativePath: newPath,
            reason: 'Rinomina/spostamento rilevato su Drive ($oldPath → $newPath)',
            localSize: loc.size,
            localModifiedMs: loc.modifiedMs,
            localMd5: loc.md5,
            remoteFileId: rem.id,
            remoteSize: rem.size,
            remoteModifiedMs: rem.modifiedMs,
            remoteMd5: rem.md5,
            remoteVersion: rem.version,
            canTrashRemote: rem.canTrash,
          ),
        );
      } else {
        actions.add(
          SyncAction(
            type: SyncActionType.skip,
            relativePath: oldPath,
            targetRelativePath: newPath,
            reason:
                'Spostamento remoto rilevato ($oldPath → $newPath), '
                'nessuna rinomina locale in modalità ${pair.mode.label}',
            localSize: loc.size,
            localModifiedMs: loc.modifiedMs,
            localMd5: loc.md5,
            remoteFileId: rem.id,
            remoteSize: rem.size,
            remoteModifiedMs: rem.modifiedMs,
            remoteMd5: rem.md5,
            remoteVersion: rem.version,
            canTrashRemote: rem.canTrash,
          ),
        );
      }
    } else {
      // Il file è stato modificato localmente E spostato su Drive: gestisci conflitto.
      _emitConflictActions(
        actions: actions,
        strategy: pair.conflictStrategy,
        path: oldPath,
        local: loc,
        remote: rem,
        reason: 'Conflitto spostamento/modifica ($oldPath spostato in $newPath su Drive)',
        now: timestamp,
        targetPathOnRemoteRename: newPath,
      );
    }
  }

  // 5. Unione ordinata di tutti i percorsi rimanenti da valutare.
  final allKeys = <String>{
    ...localByKey.keys,
    ...remoteByKey.keys,
    ...baseByKey.keys,
  }..removeAll(handledKeys);

  final sortedKeys = allKeys.toList()..sort();

  for (final key in sortedKeys) {
    final loc = localByKey[key];
    final rem = remoteByKey[key];
    final base = baseByKey[key];
    final path =
        localPathByKey[key] ?? remotePathByKey[key] ?? basePathByKey[key]!;

    switch (pair.mode) {
      case SyncMode.twoWay:
        _planTwoWay(
          actions: actions,
          warnings: warnings,
          strategy: pair.conflictStrategy,
          path: path,
          local: loc,
          remote: rem,
          base: base,
          now: timestamp,
        );
      case SyncMode.uploadOnly:
        _planUploadOnly(
          actions: actions,
          path: path,
          local: loc,
          remote: rem,
          base: base,
          deleteLocalAfterUpload: false,
        );
      case SyncMode.uploadThenDelete:
        _planUploadOnly(
          actions: actions,
          path: path,
          local: loc,
          remote: rem,
          base: base,
          deleteLocalAfterUpload: true,
        );
      case SyncMode.downloadOnly:
        _planDownloadOnly(
          actions: actions,
          path: path,
          local: loc,
          remote: rem,
          base: base,
          deleteRemoteAfterDownload: false,
        );
      case SyncMode.downloadThenDelete:
        _planDownloadOnly(
          actions: actions,
          path: path,
          local: loc,
          remote: rem,
          base: base,
          deleteRemoteAfterDownload: true,
        );
      case SyncMode.uploadMirror:
        _planUploadMirror(
          actions: actions,
          warnings: warnings,
          path: path,
          local: loc,
          remote: rem,
          base: base,
        );
      case SyncMode.downloadMirror:
        _planDownloadMirror(
          actions: actions,
          path: path,
          local: loc,
          remote: rem,
          base: base,
        );
    }
  }

  // 6. Kill switch sulle cancellazioni massive.
  final deletionsLocal =
      actions.where((a) => a.type == SyncActionType.deleteLocal).length;
  final deletionsRemote =
      actions.where((a) => a.type == SyncActionType.deleteRemote).length;
  final totalDeletes = deletionsLocal + deletionsRemote;

  final totalTracked = baseByKey.isNotEmpty
      ? baseByKey.length
      : (localByKey.length >= remoteByKey.length
          ? localByKey.length
          : remoteByKey.length);

  final exceedsCount = totalDeletes > pair.constraints.maxDeleteCount;
  final exceedsPercent = totalTracked > 0 &&
      (totalDeletes / totalTracked) > pair.constraints.maxDeletePercent &&
      totalDeletes >= 5;

  if (!confirmMassDelete && (exceedsCount || exceedsPercent)) {
    final percent = totalTracked > 0
        ? (totalDeletes * 100 / totalTracked).toStringAsFixed(1)
        : '100.0';
    final reason =
        'Blocco di sicurezza attivato: previste $totalDeletes eliminazioni '
        '($deletionsLocal locali, $deletionsRemote su Drive; $percent% di '
        '$totalTracked file tracciati), oltre le soglie configurate '
        '(max ${pair.constraints.maxDeleteCount} file o '
        '${(pair.constraints.maxDeletePercent * 100).toStringAsFixed(0)}%). '
        'Conferma manualmente per procedere.';
    return SyncPlan(
      actions: actions,
      warnings: [...warnings, reason],
      skippedExcluded: skippedExcluded,
      abortedKillSwitch: true,
      killSwitchReason: reason,
    );
  }

  return SyncPlan(
    actions: actions,
    warnings: warnings,
    skippedExcluded: skippedExcluded,
  );
}

void _planTwoWay({
  required List<SyncAction> actions,
  required List<String> warnings,
  required ConflictStrategy strategy,
  required String path,
  required LocalEntry? local,
  required RemoteEntry? remote,
  required SyncEntryRecord? base,
  required DateTime now,
}) {
  // Caso 1: assente su entrambi i lati.
  if (local == null && remote == null) return;

  // Caso 2: solo locale.
  if (local != null && remote == null) {
    if (base == null) {
      actions.add(_uploadAction(path, local, 'Nuovo file locale'));
      return;
    }
    final localChanged = !_localMatchesBase(local, base);
    if (!localChanged) {
      actions.add(
        SyncAction(
          type: SyncActionType.deleteLocal,
          relativePath: path,
          reason: 'File eliminato su Drive',
          localSize: local.size,
          localModifiedMs: local.modifiedMs,
          localMd5: local.md5,
        ),
      );
    } else {
      _emitDeleteModifyConflict(
        actions: actions,
        strategy: strategy,
        path: path,
        local: local,
        remote: null,
        reason: 'Conflitto: file modificato in locale ma eliminato su Drive',
      );
    }
    return;
  }

  // Caso 3: solo remoto.
  if (local == null && remote != null) {
    if (base == null) {
      actions.add(_downloadAction(path, remote, 'Nuovo file su Drive'));
      return;
    }
    final remoteChanged = !_remoteMatchesBase(remote, base);
    if (!remoteChanged) {
      if (remote.canTrash) {
        actions.add(_deleteRemoteAction(path, remote, 'File eliminato in locale'));
      } else {
        warnings.add(
          'Impossibile cestinare "$path" su Drive: permessi insufficienti (saltato).',
        );
        actions.add(
          SyncAction(
            type: SyncActionType.skip,
            relativePath: path,
            reason: 'Eliminazione remota saltata: permessi insufficienti su Drive',
            remoteFileId: remote.id,
            remoteSize: remote.size,
            remoteModifiedMs: remote.modifiedMs,
            remoteMd5: remote.md5,
            remoteVersion: remote.version,
            canTrashRemote: false,
          ),
        );
      }
    } else {
      _emitDeleteModifyConflict(
        actions: actions,
        strategy: strategy,
        path: path,
        local: null,
        remote: remote,
        reason: 'Conflitto: file modificato su Drive ma eliminato in locale',
      );
    }
    return;
  }

  // Caso 4: presente su entrambi i lati.
  final loc = local!;
  final rem = remote!;

  if (_localEqualsRemote(loc, rem)) {
    if (base == null ||
        !_localMatchesBase(loc, base) ||
        !_remoteMatchesBase(rem, base)) {
      actions.add(_recordBaseAction(path, loc, rem, 'Contenuto identico, aggiorno stato base'));
    }
    return;
  }

  if (base == null) {
    _emitConflictActions(
      actions: actions,
      strategy: strategy,
      path: path,
      local: loc,
      remote: rem,
      reason: 'Conflitto: file creato su entrambi i lati con contenuto diverso',
      now: now,
    );
    return;
  }

  final localChanged = !_localMatchesBase(loc, base);
  final remoteChanged = !_remoteMatchesBase(rem, base);

  if (localChanged && !remoteChanged) {
    actions.add(_uploadAction(path, loc, 'File modificato in locale', remote: rem));
  } else if (!localChanged && remoteChanged) {
    actions.add(_downloadAction(path, rem, 'File modificato su Drive', local: loc));
  } else {
    _emitConflictActions(
      actions: actions,
      strategy: strategy,
      path: path,
      local: loc,
      remote: rem,
      reason: 'Conflitto: file modificato sia in locale che su Drive',
      now: now,
    );
  }
}

void _planUploadOnly({
  required List<SyncAction> actions,
  required String path,
  required LocalEntry? local,
  required RemoteEntry? remote,
  required SyncEntryRecord? base,
  required bool deleteLocalAfterUpload,
}) {
  if (local == null) return;

  final suffix = deleteLocalAfterUpload
      ? ' (rimuovi locale dopo verifica)'
      : '';

  if (remote == null) {
    if (base != null) {
      final localChanged = !_localMatchesBase(local, base);
      if (base.remoteDeleted || !localChanged) {
        actions.add(
          SyncAction(
            type: SyncActionType.skip,
            relativePath: path,
            reason: base.remoteDeleted
                ? 'File già rimosso su Drive: non ricarico'
                : 'File rimosso su Drive e invariato in locale: non ricarico',
            localSize: local.size,
            localModifiedMs: local.modifiedMs,
            localMd5: local.md5,
          ),
        );
        return;
      }
      actions.add(_uploadAction(path, local, 'File modificato in locale dopo rimozione remota$suffix'));
      return;
    }
    actions.add(_uploadAction(path, local, 'Nuovo file locale$suffix'));
    return;
  }

  // Presente su entrambi i lati.
  if (_localEqualsRemote(local, remote)) {
    if (base == null ||
        !_localMatchesBase(local, base) ||
        !_remoteMatchesBase(remote, base)) {
      actions.add(_recordBaseAction(path, local, remote, 'Contenuto identico, aggiorno stato base'));
    }
    return;
  }

  if (base == null || !_localMatchesBase(local, base)) {
    actions.add(_uploadAction(path, local, 'Aggiornamento locale verso Drive$suffix', remote: remote));
  } else {
    actions.add(
      SyncAction(
        type: SyncActionType.skip,
        relativePath: path,
        reason: 'Versione remota diversa ma locale invariato: saltato in modalità solo upload',
        localSize: local.size,
        localModifiedMs: local.modifiedMs,
        localMd5: local.md5,
        remoteFileId: remote.id,
        remoteSize: remote.size,
        remoteModifiedMs: remote.modifiedMs,
        remoteMd5: remote.md5,
        remoteVersion: remote.version,
        canTrashRemote: remote.canTrash,
      ),
    );
  }
}

void _planDownloadOnly({
  required List<SyncAction> actions,
  required String path,
  required LocalEntry? local,
  required RemoteEntry? remote,
  required SyncEntryRecord? base,
  required bool deleteRemoteAfterDownload,
}) {
  if (remote == null) return;

  final suffix = deleteRemoteAfterDownload
      ? ' (rimuovi remoto dopo verifica)'
      : '';

  if (local == null) {
    if (base != null) {
      final remoteChanged = !_remoteMatchesBase(remote, base);
      if (base.localDeleted || !remoteChanged) {
        actions.add(
          SyncAction(
            type: SyncActionType.skip,
            relativePath: path,
            reason: base.localDeleted
                ? 'File già rimosso in locale: non ri-scarico'
                : 'File rimosso in locale e invariato su Drive: non ri-scarico',
            remoteFileId: remote.id,
            remoteSize: remote.size,
            remoteModifiedMs: remote.modifiedMs,
            remoteMd5: remote.md5,
            remoteVersion: remote.version,
            canTrashRemote: remote.canTrash,
          ),
        );
        return;
      }
      actions.add(_downloadAction(path, remote, 'File modificato su Drive dopo rimozione locale$suffix'));
      return;
    }
    actions.add(_downloadAction(path, remote, 'Nuovo file su Drive$suffix'));
    return;
  }

  // Presente su entrambi i lati.
  if (_localEqualsRemote(local, remote)) {
    if (base == null ||
        !_localMatchesBase(local, base) ||
        !_remoteMatchesBase(remote, base)) {
      actions.add(_recordBaseAction(path, local, remote, 'Contenuto identico, aggiorno stato base'));
    }
    return;
  }

  if (base == null || !_remoteMatchesBase(remote, base)) {
    actions.add(_downloadAction(path, remote, 'Aggiornamento da Drive verso locale$suffix', local: local));
  } else {
    actions.add(
      SyncAction(
        type: SyncActionType.skip,
        relativePath: path,
        reason: 'Versione locale diversa ma Drive invariato: saltato in modalità solo download',
        localSize: local.size,
        localModifiedMs: local.modifiedMs,
        localMd5: local.md5,
        remoteFileId: remote.id,
        remoteSize: remote.size,
        remoteModifiedMs: remote.modifiedMs,
        remoteMd5: remote.md5,
        remoteVersion: remote.version,
        canTrashRemote: remote.canTrash,
      ),
    );
  }
}

void _planUploadMirror({
  required List<SyncAction> actions,
  required List<String> warnings,
  required String path,
  required LocalEntry? local,
  required RemoteEntry? remote,
  required SyncEntryRecord? base,
}) {
  if (local != null && remote == null) {
    actions.add(_uploadAction(path, local, 'Nuovo file locale (mirror verso Drive)'));
    return;
  }

  if (local != null && remote != null) {
    if (_localEqualsRemote(local, remote)) {
      if (base == null ||
          !_localMatchesBase(local, base) ||
          !_remoteMatchesBase(remote, base)) {
        actions.add(_recordBaseAction(path, local, remote, 'Contenuto identico, aggiorno stato base'));
      }
      return;
    }
    actions.add(_uploadAction(path, local, 'Allineamento mirror verso Drive', remote: remote));
    return;
  }

  if (local == null && remote != null) {
    if (remote.canTrash) {
      actions.add(_deleteRemoteAction(path, remote, 'File extra su Drive (mirror verso Drive)'));
    } else {
      warnings.add(
        'Impossibile cestinare "$path" su Drive durante il mirror: '
        'permessi insufficienti (saltato).',
      );
      actions.add(
        SyncAction(
          type: SyncActionType.skip,
          relativePath: path,
          reason: 'Eliminazione remota saltata nel mirror: permessi insufficienti',
          remoteFileId: remote.id,
          remoteSize: remote.size,
          remoteModifiedMs: remote.modifiedMs,
          remoteMd5: remote.md5,
          remoteVersion: remote.version,
          canTrashRemote: false,
        ),
      );
    }
  }
}

void _planDownloadMirror({
  required List<SyncAction> actions,
  required String path,
  required LocalEntry? local,
  required RemoteEntry? remote,
  required SyncEntryRecord? base,
}) {
  if (remote != null && local == null) {
    actions.add(_downloadAction(path, remote, 'Nuovo file su Drive (mirror verso dispositivo)'));
    return;
  }

  if (local != null && remote != null) {
    if (_localEqualsRemote(local, remote)) {
      if (base == null ||
          !_localMatchesBase(local, base) ||
          !_remoteMatchesBase(remote, base)) {
        actions.add(_recordBaseAction(path, local, remote, 'Contenuto identico, aggiorno stato base'));
      }
      return;
    }
    actions.add(_downloadAction(path, remote, 'Allineamento mirror verso dispositivo', local: local));
    return;
  }

  if (local != null && remote == null) {
    actions.add(
      SyncAction(
        type: SyncActionType.deleteLocal,
        relativePath: path,
        reason: 'File extra locale (mirror verso dispositivo)',
        localSize: local.size,
        localModifiedMs: local.modifiedMs,
        localMd5: local.md5,
      ),
    );
  }
}

void _emitConflictActions({
  required List<SyncAction> actions,
  required ConflictStrategy strategy,
  required String path,
  required LocalEntry local,
  required RemoteEntry remote,
  required String reason,
  required DateTime now,
  String? targetPathOnRemoteRename,
}) {
  switch (strategy) {
    case ConflictStrategy.keepBoth:
      final conflictPath = conflictRenamePath(path, now);
      actions.add(
        SyncAction(
          type: SyncActionType.renameLocal,
          relativePath: path,
          targetRelativePath: conflictPath,
          reason: '$reason — rinomino copia locale in $conflictPath',
          localSize: local.size,
          localModifiedMs: local.modifiedMs,
          localMd5: local.md5,
          remoteFileId: remote.id,
          remoteSize: remote.size,
          remoteModifiedMs: remote.modifiedMs,
          remoteMd5: remote.md5,
          remoteVersion: remote.version,
          canTrashRemote: remote.canTrash,
        ),
      );
      actions.add(
        _downloadAction(
          targetPathOnRemoteRename ?? path,
          remote,
          '$reason — scarico versione remota',
        ),
      );
    case ConflictStrategy.keepNewest:
      if (local.modifiedMs >= remote.modifiedMs) {
        actions.add(
          _uploadAction(
            path,
            local,
            '$reason — mantengo versione locale (più recente)',
            remote: remote,
          ),
        );
      } else {
        actions.add(
          _downloadAction(
            targetPathOnRemoteRename ?? path,
            remote,
            '$reason — mantengo versione remota (più recente)',
            local: local,
          ),
        );
      }
    case ConflictStrategy.keepLargest:
      if (local.size >= remote.size) {
        actions.add(
          _uploadAction(
            path,
            local,
            '$reason — mantengo versione locale (più grande)',
            remote: remote,
          ),
        );
      } else {
        actions.add(
          _downloadAction(
            targetPathOnRemoteRename ?? path,
            remote,
            '$reason — mantengo versione remota (più grande)',
            local: local,
          ),
        );
      }
    case ConflictStrategy.skip:
      actions.add(
        SyncAction(
          type: SyncActionType.skip,
          relativePath: path,
          reason: '$reason — saltato come da strategia',
          localSize: local.size,
          localModifiedMs: local.modifiedMs,
          localMd5: local.md5,
          remoteFileId: remote.id,
          remoteSize: remote.size,
          remoteModifiedMs: remote.modifiedMs,
          remoteMd5: remote.md5,
          remoteVersion: remote.version,
          canTrashRemote: remote.canTrash,
        ),
      );
    case ConflictStrategy.ask:
      actions.add(
        SyncAction(
          type: SyncActionType.conflict,
          relativePath: path,
          targetRelativePath: targetPathOnRemoteRename,
          reason: reason,
          localSize: local.size,
          localModifiedMs: local.modifiedMs,
          localMd5: local.md5,
          remoteFileId: remote.id,
          remoteSize: remote.size,
          remoteModifiedMs: remote.modifiedMs,
          remoteMd5: remote.md5,
          remoteVersion: remote.version,
          canTrashRemote: remote.canTrash,
        ),
      );
  }
}

void _emitDeleteModifyConflict({
  required List<SyncAction> actions,
  required ConflictStrategy strategy,
  required String path,
  required LocalEntry? local,
  required RemoteEntry? remote,
  required String reason,
}) {
  switch (strategy) {
    case ConflictStrategy.keepBoth:
    case ConflictStrategy.keepNewest:
    case ConflictStrategy.keepLargest:
      // In un conflitto elimina-contro-modifica si conserva sempre la copia
      // ancora presente per evitare la perdita di dati.
      if (local != null) {
        actions.add(
          _uploadAction(path, local, '$reason — conservo copia locale'),
        );
      } else if (remote != null) {
        actions.add(
          _downloadAction(path, remote, '$reason — conservo copia remota'),
        );
      }
    case ConflictStrategy.skip:
      actions.add(
        SyncAction(
          type: SyncActionType.skip,
          relativePath: path,
          reason: '$reason — saltato come da strategia',
          localSize: local?.size,
          localModifiedMs: local?.modifiedMs,
          localMd5: local?.md5,
          remoteFileId: remote?.id,
          remoteSize: remote?.size,
          remoteModifiedMs: remote?.modifiedMs,
          remoteMd5: remote?.md5,
          remoteVersion: remote?.version,
          canTrashRemote: remote?.canTrash ?? true,
        ),
      );
    case ConflictStrategy.ask:
      actions.add(
        SyncAction(
          type: SyncActionType.conflict,
          relativePath: path,
          reason: reason,
          localSize: local?.size,
          localModifiedMs: local?.modifiedMs,
          localMd5: local?.md5,
          remoteFileId: remote?.id,
          remoteSize: remote?.size,
          remoteModifiedMs: remote?.modifiedMs,
          remoteMd5: remote?.md5,
          remoteVersion: remote?.version,
          canTrashRemote: remote?.canTrash ?? true,
        ),
      );
  }
}

SyncAction _uploadAction(
  String path,
  LocalEntry local,
  String reason, {
  RemoteEntry? remote,
}) =>
    SyncAction(
      type: SyncActionType.upload,
      relativePath: path,
      reason: reason,
      localSize: local.size,
      localModifiedMs: local.modifiedMs,
      localMd5: local.md5,
      remoteFileId: remote?.id,
      remoteSize: remote?.size,
      remoteModifiedMs: remote?.modifiedMs,
      remoteMd5: remote?.md5,
      remoteVersion: remote?.version,
      canTrashRemote: remote?.canTrash ?? true,
    );

SyncAction _downloadAction(
  String path,
  RemoteEntry remote,
  String reason, {
  LocalEntry? local,
}) =>
    SyncAction(
      type: SyncActionType.download,
      relativePath: path,
      reason: reason,
      localSize: local?.size,
      localModifiedMs: local?.modifiedMs,
      localMd5: local?.md5,
      remoteFileId: remote.id,
      remoteSize: remote.size,
      remoteModifiedMs: remote.modifiedMs,
      remoteMd5: remote.md5,
      remoteVersion: remote.version,
      canTrashRemote: remote.canTrash,
    );

SyncAction _deleteRemoteAction(
  String path,
  RemoteEntry remote,
  String reason,
) =>
    SyncAction(
      type: SyncActionType.deleteRemote,
      relativePath: path,
      reason: reason,
      remoteFileId: remote.id,
      remoteSize: remote.size,
      remoteModifiedMs: remote.modifiedMs,
      remoteMd5: remote.md5,
      remoteVersion: remote.version,
      canTrashRemote: remote.canTrash,
    );

SyncAction _recordBaseAction(
  String path,
  LocalEntry local,
  RemoteEntry remote,
  String reason,
) =>
    SyncAction(
      type: SyncActionType.recordBase,
      relativePath: path,
      reason: reason,
      localSize: local.size,
      localModifiedMs: local.modifiedMs,
      localMd5: local.md5,
      remoteFileId: remote.id,
      remoteSize: remote.size,
      remoteModifiedMs: remote.modifiedMs,
      remoteMd5: remote.md5,
      remoteVersion: remote.version,
      canTrashRemote: remote.canTrash,
    );

bool _localEqualsRemote(LocalEntry local, RemoteEntry remote) =>
    _sameContent(
      sizeA: local.size,
      modifiedMsA: local.modifiedMs,
      md5A: local.md5,
      sizeB: remote.size,
      modifiedMsB: remote.modifiedMs,
      md5B: remote.md5,
    );

bool _localMatchesBase(LocalEntry local, SyncEntryRecord base) {
  if (base.baseLocalSize != null || base.baseLocalModifiedMs != null || base.baseLocalMd5 != null) {
    return _sameContent(
      sizeA: local.size,
      modifiedMsA: local.modifiedMs,
      md5A: local.md5,
      sizeB: base.baseLocalSize,
      modifiedMsB: base.baseLocalModifiedMs,
      md5B: base.baseLocalMd5,
    );
  }
  return _sameContent(
    sizeA: local.size,
    modifiedMsA: local.modifiedMs,
    md5A: local.md5,
    sizeB: null,
    modifiedMsB: base.baseRemoteModifiedMs,
    md5B: base.baseRemoteMd5,
  );
}

bool _remoteMatchesBase(RemoteEntry remote, SyncEntryRecord base) {
  final expectedId = base.baseRemoteId ?? base.driveFileId;
  if (expectedId != null && expectedId.isNotEmpty && remote.id != expectedId) {
    return false;
  }
  if (remote.md5 != null &&
      remote.md5!.isNotEmpty &&
      base.baseRemoteMd5 != null &&
      base.baseRemoteMd5!.isNotEmpty) {
    return remote.md5!.toLowerCase() == base.baseRemoteMd5!.toLowerCase();
  }
  if (remote.version != null && base.baseRemoteVersion != null) {
    return remote.version == base.baseRemoteVersion;
  }
  if (base.baseRemoteModifiedMs != null) {
    return (remote.modifiedMs - base.baseRemoteModifiedMs!).abs() <=
        fat32TimestampToleranceMs;
  }
  return false;
}

bool _sameContent({
  required int? sizeA,
  required int? modifiedMsA,
  required String? md5A,
  required int? sizeB,
  required int? modifiedMsB,
  required String? md5B,
}) {
  if (md5A != null && md5A.isNotEmpty && md5B != null && md5B.isNotEmpty) {
    return md5A.toLowerCase() == md5B.toLowerCase();
  }
  if (sizeA != null &&
      sizeB != null &&
      modifiedMsA != null &&
      modifiedMsB != null) {
    return sizeA == sizeB &&
        (modifiedMsA - modifiedMsB).abs() <= fat32TimestampToleranceMs;
  }
  return false;
}
