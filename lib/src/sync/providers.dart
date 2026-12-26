import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/lock.dart';
import '../core/models.dart';
import '../data/db/database.dart';
import '../data/device_fs.dart';
import '../drive/drive_auth.dart';
import '../drive/drive_client.dart';
import '../drive/drive_remote.dart';
import 'background.dart';
import 'engine.dart';

/// Chiave di persistenza del tema in `SharedPreferences`.
const String _kThemeModeKey = 'ponte_theme_mode';

/// Provider del database SQLite principale (chiuso automaticamente al dispose).
final databaseProvider = Provider<PonteDatabase>((ref) {
  final db = PonteDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Provider del filesystem locale del dispositivo.
final localFsProvider = Provider<LocalFs>((ref) => const RealLocalFs());

/// Provider del lock esclusivo per coppia (ovverridabile da `main.dart` con
/// la directory privata `getApplicationSupportDirectory()/locks`).
final syncLockProvider = Provider<SyncLock>((ref) {
  return SyncLock(Directory(p.join(Directory.systemTemp.path, 'ponte-locks')));
});

/// Provider dell'autenticatore Google Drive v7.
final driveAuthProvider = Provider<DriveAuth>((ref) => DriveAuth());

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
