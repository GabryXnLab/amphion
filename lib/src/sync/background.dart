import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/lock.dart';
import '../core/models.dart';
import '../data/db/database.dart';
import '../data/device_fs.dart';
import '../drive/drive_auth.dart';
import '../drive/drive_client.dart';
import '../drive/drive_remote.dart';
import 'engine.dart';

/// Nome del canale MethodChannel usato per pianificare WorkManager.
const String kSyncScheduleChannel = 'amphion/sync-schedule';

/// Nome del canale MethodChannel bidirezionale per progresso e cancellazione.
const String kSyncProgressChannel = 'amphion/sync-progress';

/// Nome del canale MethodChannel per leggere lo stato della rete Android.
const String kNetworkChannel = 'amphion/network';

/// Bridge verso i canali nativi Kotlin (`SyncScheduler`, `SyncWorker`, `NetworkWatcher`).
class SyncSchedulerBridge {
  const SyncSchedulerBridge._();

  static const MethodChannel _scheduleChannel =
      MethodChannel(kSyncScheduleChannel);
  static const MethodChannel _networkChannel = MethodChannel(kNetworkChannel);

  /// Pianifica il worker globale periodico in base ai vincoli delle coppie abilitate.
  ///
  /// Se nessuna coppia è abilitata annulla la pianificazione esistente.
  static Future<void> scheduleFromPairs(List<SyncPairConfig> pairs) async {
    final enabled = pairs.where((pair) => pair.enabled).toList(growable: false);
    if (enabled.isEmpty) {
      await cancel();
      return;
    }

    var minInterval = enabled.first.constraints.intervalMinutes;
    var wifiOnly = true;
    var requiresCharging = false;
    var requiresBatteryNotLow = false;

    for (final pair in enabled) {
      if (pair.constraints.intervalMinutes < minInterval) {
        minInterval = pair.constraints.intervalMinutes;
      }
      // Se almeno una coppia consente rete dati mobile, rilassa il vincolo Wi-Fi.
      if (!pair.constraints.wifiOnly) {
        wifiOnly = false;
      }
      if (pair.constraints.chargingOnly) {
        requiresCharging = true;
      }
      if (pair.constraints.minBatteryPercent > 0) {
        requiresBatteryNotLow = true;
      }
    }

    try {
      await _scheduleChannel.invokeMethod<void>('schedule', {
        'intervalMinutes': minInterval,
        'wifiOnly': wifiOnly,
        'requiresCharging': requiresCharging,
        'requiresBatteryNotLow': requiresBatteryNotLow,
      });
    } on MissingPluginException {
      // Non disponibile in test o su piattaforme senza plugin nativo.
    } on PlatformException {
      // Fallimento non fatale della pianificazione background.
    }
  }

  /// Richiede l'esecuzione immediata del worker globale in background.
  static Future<void> runNow({
    bool wifiOnly = false,
    bool requiresCharging = false,
    bool requiresBatteryNotLow = false,
  }) async {
    try {
      await _scheduleChannel.invokeMethod<void>('runNow', {
        'wifiOnly': wifiOnly,
        'requiresCharging': requiresCharging,
        'requiresBatteryNotLow': requiresBatteryNotLow,
      });
    } on MissingPluginException {
      // Ignora fuori da Android.
    } on PlatformException {
      // Ignora errori piattaforma non fatali.
    }
  }

  /// Annulla tutte le esecuzioni WorkManager pianificate.
  static Future<void> cancel() async {
    try {
      await _scheduleChannel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      // Ignora fuori da Android.
    } on PlatformException {
      // Ignora errori piattaforma non fatali.
    }
  }

  /// Rileva lo stato di rete corrente dal canale `amphion/network`.
  static Future<NetworkState> currentNetworkState() async {
    try {
      final raw = await _networkChannel.invokeMethod<String>('getNetworkType');
      return switch (raw) {
        'wifi' => NetworkState.wifi,
        'cellular' => NetworkState.cellular,
        'offline' => NetworkState.offline,
        _ => NetworkState.unknown,
      };
    } on MissingPluginException {
      return NetworkState.unknown;
    } on PlatformException {
      return NetworkState.unknown;
    }
  }
}

/// Esegue tutte le coppie abilitate in serie dentro l'isolate headless di WorkManager.
///
/// Apre `AmphionDatabase` con `WAL` + `shareAcrossIsolates: true` (default di
/// `AmphionDatabase`), ascolta `cancel` sul canale `amphion/sync-progress`, riporta
/// l'avanzamento alla notifica foreground e chiude sempre con `done` o `retry`.
Future<void> runBackgroundSyncEntrypoint() async {
  WidgetsFlutterBinding.ensureInitialized();

  const progressChannel = MethodChannel(kSyncProgressChannel);
  var cancelled = false;
  var shouldRetry = false;

  progressChannel.setMethodCallHandler((call) async {
    if (call.method == 'cancel') {
      cancelled = true;
    }
  });

  final db = AmphionDatabase();
  final clients = <String, DriveClient>{};

  try {
    final supportDir = await getApplicationSupportDirectory();
    final lock = SyncLock(Directory(p.join(supportDir.path, 'locks')));
    const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
    final auth = DriveAuth(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );

    final engine = SyncEngine(
      db: db,
      localFs: const RealLocalFs(),
      lock: lock,
      networkStateProvider: SyncSchedulerBridge.currentNetworkState,
      remoteFactory: (pair) {
        final existing = clients[pair.accountId];
        if (existing != null) return GoogleDriveRemote(existing);
        final client = DriveClient(
          tokenProvider: auth.tokenProviderFor(pair.accountEmail),
        );
        clients[pair.accountId] = client;
        return GoogleDriveRemote(client);
      },
    );

    final pairs = await db.getEnabledPairs();
    if (pairs.isEmpty) {
      await _safeInvoke(progressChannel, 'done');
      return;
    }

    for (var i = 0; i < pairs.length; i++) {
      if (cancelled) break;
      final pair = pairs[i];
      await _safeInvoke(progressChannel, 'progress', {
        'title': 'Sincronizzazione con Drive',
        'text': pair.name,
        'current': i,
        'total': pairs.length,
      });

      try {
        final summary = await engine.run(
          pair,
          respectConstraints: true,
          isCancelled: () => cancelled,
          onProgress: (progress) {
            _safeInvoke(progressChannel, 'progress', {
              'title': pair.name,
              'text': progress.currentFile ?? progress.phase,
              'current': progress.doneFiles,
              'total': progress.totalFiles,
            });
          },
        );
        if (summary.status == SyncRunStatus.failed && summary.errors > 0) {
          shouldRetry = true;
        }
      } on SyncLockException {
        // Un'altra sincronizzazione sta già girando su questa coppia.
        continue;
      } catch (_) {
        shouldRetry = true;
      }
    }

    if (shouldRetry && !cancelled) {
      await _safeInvoke(progressChannel, 'retry');
    } else {
      await _safeInvoke(progressChannel, 'done');
    }
  } catch (_) {
    await _safeInvoke(progressChannel, 'retry');
  } finally {
    progressChannel.setMethodCallHandler(null);
    for (final client in clients.values) {
      client.close(force: true);
    }
    await db.close();
  }
}

Future<void> _safeInvoke(
  MethodChannel channel,
  String method, [
  Map<String, Object?>? arguments,
]) async {
  try {
    await channel.invokeMethod<void>(method, arguments);
  } on MissingPluginException {
    // Non disponibile fuori da Android.
  } on PlatformException {
    // Ignora errori di comunicazione della notifica durante lo shutdown.
  }
}
