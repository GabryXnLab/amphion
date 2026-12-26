import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Eccezione sollevata quando non è possibile acquisire il lock di una coppia.
class SyncLockException implements Exception {
  const SyncLockException(this.pairId, this.message);

  final String pairId;
  final String message;

  @override
  String toString() => 'SyncLockException($pairId): $message';
}

/// Lock esclusivo per una coppia di sincronizzazione.
///
/// I file `.lock` vivono sempre dentro [lockDir] (spazio privato dell'app),
/// mai dentro `localPath`. Combina un mutex statico in-process (per evitare
/// conflitti tra più `FlutterEngine` nello stesso processo dove `fcntl` non
/// isola i thread) e un file lock atomico `create(exclusive: true)`.
class SyncLock {
  SyncLock(this.lockDir);

  /// Directory dedicata ai file `.lock` (es. `<appSupportDir>/locks`).
  final Directory lockDir;

  /// Catena di future attiva per ciascun `pairId` nello stesso processo.
  static final Map<String, Future<void>> _inProcessLocks = {};

  /// Esegue [body] tenendo il lock esclusivo per [pairId].
  Future<T> withLock<T>(
    String pairId,
    Future<T> Function() body,
  ) async {
    final key = _sanitizePairId(pairId);

    // 1. Verifica lock in-process immediata per fallire rapido se già occupato.
    if (_inProcessLocks.containsKey(key)) {
      throw SyncLockException(
        pairId,
        'Sincronizzazione già in corso nello stesso processo',
      );
    }

    final completer = Completer<void>();
    _inProcessLocks[key] = completer.future;

    File? lockFile;
    var fileAcquired = false;
    try {
      await lockDir.create(recursive: true);
      lockFile = File(p.join(lockDir.path, '$key.lock'));
      try {
        await lockFile.create(exclusive: true);
        fileAcquired = true;
      } on FileSystemException catch (e) {
        throw SyncLockException(
          pairId,
          'File di lock già presente o non creabile: ${e.message}',
        );
      }

      await lockFile.writeAsString(
        'pid=$pid startedAt=${DateTime.now().toUtc().toIso8601String()}\n',
        flush: true,
      );

      return await body();
    } finally {
      if (fileAcquired && lockFile != null) {
        try {
          if (await lockFile.exists()) {
            await lockFile.delete();
          }
        } on FileSystemException {
          // Ignora errori in pulizia finale per non mascherare l'errore reale.
        }
      }
      _inProcessLocks.remove(key);
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  static String _sanitizePairId(String pairId) {
    final sanitized = pairId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return sanitized.isEmpty ? 'default' : sanitized;
  }
}
