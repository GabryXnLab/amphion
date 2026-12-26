import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/lock.dart';
import '../core/models.dart';
import '../data/config_backup.dart';
import '../data/db/database.dart';
import '../data/device_fs.dart';
import '../data/hestia_client.dart';
import '../drive/cloud_routines.dart';
import '../drive/drive_auth.dart';
import '../drive/drive_client.dart';
import '../drive/drive_remote.dart';
import 'background.dart';
import 'engine.dart';

/// Chiave di persistenza del tema in `SharedPreferences`.
const String _kThemeModeKey = 'amphion_theme_mode';

/// Provider del database SQLite principale (chiuso automaticamente al dispose).
final databaseProvider = Provider<AmphionDatabase>((ref) {
  final db = AmphionDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Provider del filesystem locale del dispositivo.
final localFsProvider = Provider<LocalFs>((ref) => const RealLocalFs());

/// Provider del lock esclusivo per coppia (ovverridabile da `main.dart` con
/// la directory privata `getApplicationSupportDirectory()/locks`).
final syncLockProvider = Provider<SyncLock>((ref) {
  return SyncLock(Directory(p.join(Directory.systemTemp.path, 'amphion-locks')));
});

const String _googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

/// Provider dell'autenticatore Google Drive v7.
final driveAuthProvider = Provider<DriveAuth>(
  (ref) => DriveAuth(
    serverClientId: _googleServerClientId.isEmpty ? null : _googleServerClientId,
  ),
);

/// Provider del motore di sincronizzazione collegato a DB, FS, lock e Drive.
final syncEngineProvider = Provider<SyncEngine>((ref) {
  final db = ref.watch(databaseProvider);
  final localFs = ref.watch(localFsProvider);
  final lock = ref.watch(syncLockProvider);
  final auth = ref.watch(driveAuthProvider);
  final clients = <String, DriveClient>{};

  ref.onDispose(() {
    for (final client in clients.values) {
      client.close(force: true);
    }
    clients.clear();
  });

  return SyncEngine(
    db: db,
    localFs: localFs,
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
});

/// Notifier per il tema dell'app (`system`, `light`, `dark`) salvato in locale.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _loadSavedMode();
    return ThemeMode.system;
  }

  Future<void> _loadSavedMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kThemeModeKey);
      final loaded = switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      if (state != loaded) {
        state = loaded;
      }
    } catch (_) {
      // Mantiene il default di sistema se SharedPreferences non è disponibile.
    }
  }

  /// Imposta e persiste la modalità del tema.
  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModeKey, mode.name);
    } catch (_) {
      // Ignora errori di persistenza non critici.
    }
  }
}

/// Provider della modalità del tema (Riverpod 3 `NotifierProvider`).
final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Stream reattivo degli account Google Drive collegati.
final accountsProvider = StreamProvider<List<DriveAccountInfo>>((ref) {
  return ref.watch(databaseProvider).watchAccounts();
});

/// Stream reattivo delle coppie di sincronizzazione configurate.
final pairsProvider = StreamProvider<List<SyncPairConfig>>((ref) {
  return ref.watch(databaseProvider).watchPairs();
});

/// Stream reattivo dei conflitti ancora aperti.
final openConflictsProvider = StreamProvider<List<SyncConflictItem>>((ref) {
  return ref.watch(databaseProvider).watchOpenConflicts();
});

/// Stream reattivo delle esecuzioni più recenti.
final recentRunsProvider = StreamProvider<List<SyncRunSummary>>((ref) {
  return ref.watch(databaseProvider).watchRecentRuns(limit: 50);
});

/// Stato live della sincronizzazione attiva nella sessione corrente.
class ActiveSyncState {
  const ActiveSyncState({
    this.isRunning = false,
    this.cancelRequested = false,
    this.activePairId,
    this.progress,
    this.lastSummary,
    this.lastError,
  });

  final bool isRunning;
  final bool cancelRequested;
  final String? activePairId;
  final SyncProgress? progress;
  final SyncRunSummary? lastSummary;
  final String? lastError;

  bool get isBusy => isRunning;

  String? get lastMessage => lastError ?? lastSummary?.errorSummary;

  ActiveSyncState copyWith({
    bool? isRunning,
    bool? cancelRequested,
    String? activePairId,
    bool clearActivePairId = false,
    SyncProgress? progress,
    bool clearProgress = false,
    SyncRunSummary? lastSummary,
    String? lastError,
    bool clearLastError = false,
  }) =>
      ActiveSyncState(
        isRunning: isRunning ?? this.isRunning,
        cancelRequested: cancelRequested ?? this.cancelRequested,
        activePairId:
            clearActivePairId ? null : (activePairId ?? this.activePairId),
        progress: clearProgress ? null : (progress ?? this.progress),
        lastSummary: lastSummary ?? this.lastSummary,
        lastError: clearLastError ? null : (lastError ?? this.lastError),
      );
}

/// Notifier che espone azioni di sincronizzazione, anteprima e conflitti.
class ActiveSyncNotifier extends Notifier<ActiveSyncState> {
  @override
  ActiveSyncState build() => const ActiveSyncState();

  /// Avvia la sincronizzazione di una singola coppia.
  Future<SyncRunSummary?> syncPair(
    SyncPairConfig pair, {
    bool dryRun = false,
    bool baselineOnly = false,
    bool confirmMassDelete = false,
  }) async {
    if (state.isRunning) return null;

    state = ActiveSyncState(
      isRunning: true,
      cancelRequested: false,
      activePairId: pair.id,
      progress: SyncProgress(
        pairId: pair.id,
        pairName: pair.name,
        phase: 'Avvio',
      ),
    );

    final engine = ref.read(syncEngineProvider);
    try {
      final summary = await engine.run(
        pair,
        dryRun: dryRun,
        baselineOnly: baselineOnly,
        confirmMassDelete: confirmMassDelete,
        onProgress: (progress) {
          state = state.copyWith(progress: progress);
        },
        isCancelled: () => state.cancelRequested,
      );
      state = ActiveSyncState(
        isRunning: false,
        cancelRequested: false,
        lastSummary: summary,
        lastError: summary.status == SyncRunStatus.failed
            ? summary.errorSummary
            : null,
      );
      return summary;
    } catch (e) {
      state = ActiveSyncState(
        isRunning: false,
        cancelRequested: false,
        lastError: e.toString(),
      );
      return null;
    }
  }

  /// Sincronizza in serie tutte le coppie abilitate.
  Future<List<SyncRunSummary>> syncAll({bool confirmMassDelete = false}) async {
    if (state.isRunning) return const [];

    final db = ref.read(databaseProvider);
    final engine = ref.read(syncEngineProvider);
    final pairs = await db.getEnabledPairs();
    final summaries = <SyncRunSummary>[];

    state = const ActiveSyncState(
      isRunning: true,
      cancelRequested: false,
    );

    try {
      for (final pair in pairs) {
        if (state.cancelRequested) break;
        state = state.copyWith(
          activePairId: pair.id,
          progress: SyncProgress(
            pairId: pair.id,
            pairName: pair.name,
            phase: 'Avvio',
          ),
        );
        final summary = await engine.run(
          pair,
          confirmMassDelete: confirmMassDelete,
          onProgress: (progress) {
            state = state.copyWith(progress: progress);
          },
          isCancelled: () => state.cancelRequested,
        );
        summaries.add(summary);
      }

      state = ActiveSyncState(
        isRunning: false,
        cancelRequested: false,
        lastSummary: summaries.isNotEmpty ? summaries.last : null,
      );
      return summaries;
    } catch (e) {
      state = ActiveSyncState(
        isRunning: false,
        cancelRequested: false,
        lastSummary: summaries.isNotEmpty ? summaries.last : null,
        lastError: e.toString(),
      );
      return summaries;
    }
  }

  /// Calcola un'anteprima dry-run per [pair] senza scrivere sui filesystem.
  Future<SyncPlan?> previewPair(
    SyncPairConfig pair, {
    bool baselineOnly = false,
    bool confirmMassDelete = false,
  }) async {
    final engine = ref.read(syncEngineProvider);
    try {
      return await engine.preview(
        pair,
        baselineOnly: baselineOnly,
        confirmMassDelete: confirmMassDelete,
      );
    } catch (e) {
      state = state.copyWith(lastError: e.toString());
      return null;
    }
  }

  /// Risolve un conflitto aperto con verifica stale preventiva.
  Future<void> resolveConflict(
    SyncConflictItem conflict,
    SyncPairConfig pair,
    String choice,
  ) async {
    final engine = ref.read(syncEngineProvider);
    await engine.resolveConflict(conflict, pair, choice);
  }

  /// Richiede l'annullamento cooperativo della sincronizzazione in corso.
  void cancelActive() {
    if (!state.isRunning) return;
    state = state.copyWith(cancelRequested: true);
  }
}

/// Provider di stato e comandi della sincronizzazione attiva.
final activeSyncProvider =
    NotifierProvider<ActiveSyncNotifier, ActiveSyncState>(
  ActiveSyncNotifier.new,
);

/// Configurazione Hestia letta dai `--dart-define` di compilazione.
final hestiaConfigProvider = Provider<HestiaConfig>((ref) {
  return HestiaConfig.fromEnvironment();
});

/// Client HTTP puro per il backend Hestia (GoTrue + PostgREST).
final hestiaClientProvider = Provider<HestiaClient>((ref) {
  final client = HestiaClient(config: ref.watch(hestiaConfigProvider));
  ref.onDispose(client.close);
  return client;
});

/// Notifier per l'identità persistente del dispositivo corrente.
class DeviceIdentityNotifier extends Notifier<DeviceIdentity> {
  @override
  DeviceIdentity build() {
    final initial = DeviceIdentity.generate();
    _load(initial);
    return initial;
  }

  Future<void> _load(DeviceIdentity fallback) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(deviceIdentityPrefsKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          state = DeviceIdentity.fromJson(decoded);
          return;
        }
      }
      await _persist(fallback);
    } catch (_) {
      // Mantiene l'identità in memoria se SharedPreferences non è disponibile.
    }
  }

  Future<void> _persist(DeviceIdentity identity) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        deviceIdentityPrefsKey,
        jsonEncode(identity.toJson()),
      );
    } catch (_) {
      // Ignora errori di persistenza non critici.
    }
  }

  /// Aggiorna e persiste il nome leggibile del dispositivo corrente.
  Future<void> setName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final updated = state.copyWith(
      deviceName: trimmed,
      updatedAt: DateTime.now().toUtc(),
    );
    state = updated;
    await _persist(updated);
  }
}

/// Provider dell'identità del dispositivo corrente.
final deviceIdentityProvider =
    NotifierProvider<DeviceIdentityNotifier, DeviceIdentity>(
  DeviceIdentityNotifier.new,
);

/// Notifier della sessione utente Hestia.
///
/// La sessione viene salvata in `SharedPreferences` sotto
/// [hestiaSessionPrefsKey]; su mobile si potrà migrare a
/// `flutter_secure_storage`.
class HestiaSessionNotifier extends Notifier<HestiaSession?> {
  @override
  HestiaSession? build() {
    _loadSaved();
    return null;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(hestiaSessionPrefsKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        final loaded = HestiaSession.fromJson(decoded);
        if (loaded.accessToken.isNotEmpty) {
          state = loaded;
        }
      }
    } catch (_) {
      // Ignora sessioni corrotte o SharedPreferences non disponibile.
    }
  }

  Future<void> _persist(HestiaSession? session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (session == null) {
        await prefs.remove(hestiaSessionPrefsKey);
      } else {
        await prefs.setString(
          hestiaSessionPrefsKey,
          jsonEncode(session.toJson()),
        );
      }
    } catch (_) {
      // Ignora errori di persistenza non critici.
    }
  }

  /// Accesso principale con email e password.
  Future<HestiaSession> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final session = await ref.read(hestiaClientProvider).signInWithPassword(
          email: email,
          password: password,
        );
    state = session;
    await _persist(session);
    return session;
  }

  /// Registrazione con email e password.
  Future<HestiaAuthOutcome> signUp({
    required String email,
    required String password,
  }) async {
    final outcome = await ref.read(hestiaClientProvider).signUp(
          email: email,
          password: password,
        );
    final session = outcome.session;
    if (session != null) {
      state = session;
      await _persist(session);
    }
    return outcome;
  }

  /// Accesso secondario con ID token Google.
  Future<HestiaSession> signInWithGoogleIdToken(String idToken) async {
    final session =
        await ref.read(hestiaClientProvider).signInWithGoogleIdToken(idToken);
    state = session;
    await _persist(session);
    return session;
  }

  /// Verifica un codice OTP inviato via email.
  Future<HestiaAuthOutcome> verifyOtp({
    required String type,
    required String email,
    required String token,
  }) async {
    final outcome = await ref.read(hestiaClientProvider).verifyOtp(
          type: type,
          email: email,
          token: token,
        );
    final session = outcome.session;
    if (session != null) {
      state = session;
      await _persist(session);
    }
    return outcome;
  }

  /// Invia email di recupero password.
  Future<void> recoverPassword(String email) {
    return ref.read(hestiaClientProvider).recoverPassword(email);
  }

  /// Imposta o cambia la password per l'account autenticato.
  Future<void> updatePassword(String newPassword) async {
    final session = await ensureValidSession();
    await ref.read(hestiaClientProvider).updatePassword(
          accessToken: session.accessToken,
          newPassword: newPassword,
        );
  }

  /// Restituisce una sessione valida, rinnovando il token se scaduto.
  Future<HestiaSession> ensureValidSession() async {
    final current = state;
    if (current == null || current.accessToken.isEmpty) {
      throw const HestiaException(
        kind: HestiaErrorKind.signedOut,
        message: 'Accedi al tuo account Amphion per continuare.',
      );
    }
    if (!current.isExpired) return current;

    if (current.refreshToken.isEmpty) {
      await clearLocal();
      throw const HestiaException(
        kind: HestiaErrorKind.signedOut,
        message: 'Sessione scaduta: effettua nuovamente l\'accesso.',
      );
    }
    try {
      final refreshed = await ref
          .read(hestiaClientProvider)
          .refreshSession(current.refreshToken);
      state = refreshed;
      await _persist(refreshed);
      return refreshed;
    } on HestiaException catch (err) {
      if (err.isSignedOut) {
        await clearLocal();
      }
      rethrow;
    }
  }

  /// Rimuove la sessione locale senza chiamare il server.
  Future<void> clearLocal() async {
    state = null;
    await _persist(null);
  }

  /// Disconnette l'account Hestia.
  Future<void> signOut() async {
    final current = state;
    if (current != null && current.accessToken.isNotEmpty) {
      try {
        await ref.read(hestiaClientProvider).signOut(current.accessToken);
      } catch (_) {
        // Puliamo comunque la sessione locale anche se offline.
      }
    }
    await clearLocal();
  }
}

/// Provider della sessione utente Hestia corrente.
final hestiaSessionProvider =
    NotifierProvider<HestiaSessionNotifier, HestiaSession?>(
  HestiaSessionNotifier.new,
);

/// Operazioni ad alto livello per salvare/ripristinare le routine su Hestia.
class CloudRoutinesController {
  const CloudRoutinesController(this._ref);

  final Ref _ref;

  /// Salva su Hestia tutte le coppie locali associate al dispositivo corrente.
  Future<DeviceRoutineBackup> saveCurrentDevice() async {
    final session =
        await _ref.read(hestiaSessionProvider.notifier).ensureValidSession();
    final device = _ref.read(deviceIdentityProvider);
    final pairs = await _ref.read(databaseProvider).getPairs();
    final pairsJson = serializePairsForCloud(pairs);
    final record = await _ref.read(hestiaClientProvider).upsertDeviceRoutines(
          accessToken: session.accessToken,
          userId: session.user.id,
          deviceId: device.deviceId,
          deviceName: device.deviceName,
          pairsJson: pairsJson,
          pairCount: pairs.length,
        );
    return DeviceRoutineBackup.fromHestiaRecord(record);
  }

  /// Elenca tutti i backup per dispositivo salvati sull'account Hestia.
  Future<List<DeviceRoutineBackup>> listDevices() async {
    final session =
        await _ref.read(hestiaSessionProvider.notifier).ensureValidSession();
    final records = await _ref.read(hestiaClientProvider).listDeviceRoutines(
          accessToken: session.accessToken,
        );
    return records
        .map(DeviceRoutineBackup.fromHestiaRecord)
        .toList(growable: false);
  }

  /// Elimina dal cloud il backup di un dispositivo specifico.
  Future<void> deleteDevice(String deviceId) async {
    final session =
        await _ref.read(hestiaSessionProvider.notifier).ensureValidSession();
    await _ref.read(hestiaClientProvider).deleteDeviceRoutines(
          accessToken: session.accessToken,
          deviceId: deviceId,
        );
  }

  /// Ripristina in locale le coppie di [backup] rimappando le email sugli
  /// account Google Drive attualmente collegati.
  Future<ConfigImportResult> restoreBackup(DeviceRoutineBackup backup) async {
    final db = _ref.read(databaseProvider);
    final accounts = await db.getAccounts();
    final emailToId = {for (final acc in accounts) acc.email: acc.id};
    final result = restoreFromBackup(
      backup: backup,
      emailToAccountId: emailToId,
    );
    for (final pair in result.pairs) {
      await db.upsertPair(pair);
    }
    return result;
  }
}

/// Provider del controller cloud per le routine su Hestia.
final cloudRoutinesControllerProvider = Provider<CloudRoutinesController>(
  CloudRoutinesController.new,
);
