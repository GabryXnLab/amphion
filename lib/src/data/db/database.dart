import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/models.dart';

part 'database.g.dart';

/// Account Google Drive collegati all'applicazione.
class DriveAccounts extends Table {
  TextColumn get id => text()();
  TextColumn get email => text().unique()();
  TextColumn get displayName => text().nullable()();
  TextColumn get photoUrl => text().nullable()();
  BoolColumn get needsReauth => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Coppie configurate cartella locale ↔ cartella Google Drive.
class SyncPairs extends Table {
  TextColumn get id => text()();
  TextColumn get accountId =>
      text().references(DriveAccounts, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get localPath => text()();
  TextColumn get driveFolderId => text()();
  TextColumn get driveFolderName => text()();
  TextColumn get mode => text()();
  TextColumn get conflictStrategy => text()();
  TextColumn get filterJson => text()();
  TextColumn get constraintsJson => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get startPageToken => text().nullable()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();
  TextColumn get lastStatus => text().nullable()();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Stato base separato a tre vie per ogni percorso tracciato in una coppia.
@TableIndex(
  name: 'idx_sync_entries_pair_drive_file',
  columns: {#pairId, #driveFileId},
)
class SyncEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pairId =>
      text().references(SyncPairs, #id, onDelete: KeyAction.cascade)();
  TextColumn get relativePath => text()();
  TextColumn get driveFileId => text().nullable()();
  BoolColumn get isDir => boolean().withDefault(const Constant(false))();
  IntColumn get baseLocalSize => integer().nullable()();
  IntColumn get baseLocalModifiedMs => integer().nullable()();
  TextColumn get baseLocalMd5 => text().nullable()();
  TextColumn get baseRemoteId => text().nullable()();
  TextColumn get baseRemoteMd5 => text().nullable()();
  TextColumn get baseRemoteVersion => text().nullable()();
  IntColumn get baseRemoteModifiedMs => integer().nullable()();
  BoolColumn get localDeleted => boolean().withDefault(const Constant(false))();
  BoolColumn get remoteDeleted =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {pairId, relativePath},
      ];
}

/// Coda dei conflitti in attesa di risoluzione manuale (`ConflictStrategy.ask`).
class SyncConflicts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pairId =>
      text().references(SyncPairs, #id, onDelete: KeyAction.cascade)();
  TextColumn get relativePath => text()();
  IntColumn get localSize => integer().nullable()();
  IntColumn get localModifiedMs => integer().nullable()();
  TextColumn get localMd5 => text().nullable()();
  TextColumn get remoteFileId => text().nullable()();
  IntColumn get remoteSize => integer().nullable()();
  IntColumn get remoteModifiedMs => integer().nullable()();
  TextColumn get remoteMd5 => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  DateTimeColumn get createdAt => dateTime()();
}

/// Storico delle esecuzioni di sincronizzazione.
class SyncRuns extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pairId =>
      text().references(SyncPairs, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  TextColumn get status => text()();
  BoolColumn get isDryRun => boolean().withDefault(const Constant(false))();
  IntColumn get uploaded => integer().withDefault(const Constant(0))();
  IntColumn get downloaded => integer().withDefault(const Constant(0))();
  IntColumn get deleted => integer().withDefault(const Constant(0))();
  IntColumn get skipped => integer().withDefault(const Constant(0))();
  IntColumn get conflicts => integer().withDefault(const Constant(0))();
  IntColumn get errors => integer().withDefault(const Constant(0))();
  IntColumn get bytesUp => integer().withDefault(const Constant(0))();
  IntColumn get bytesDown => integer().withDefault(const Constant(0))();
  TextColumn get errorSummary => text().nullable()();
}

/// Log dettagliati associati a ciascuna esecuzione.
class SyncLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get runId =>
      integer().references(SyncRuns, #id, onDelete: KeyAction.cascade)();
  TextColumn get level => text()();
  TextColumn get path => text().nullable()();
  TextColumn get action => text().nullable()();
  TextColumn get message => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Database SQLite principale di Amphion, condiviso tra UI e isolate di background.
@DriftDatabase(
  tables: [
    DriveAccounts,
    SyncPairs,
    SyncEntries,
    SyncConflicts,
    SyncRuns,
    SyncLogs,
  ],
)
class AmphionDatabase extends _$AmphionDatabase {
  AmphionDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  /// Costruttore di comodo per test in-memory (es. `NativeDatabase.memory()`).
  AmphionDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        beforeOpen: (details) async {
          // Garantisce i vincoli FK anche su database in-memory di test.
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  static QueryExecutor _openConnection() => driftDatabase(
        name: 'amphion',
        native: DriftNativeOptions(
          shareAcrossIsolates: true,
          setup: (db) {
            db.execute('PRAGMA journal_mode = WAL;');
            db.execute('PRAGMA busy_timeout = 5000;');
            db.execute('PRAGMA foreign_keys = ON;');
          },
        ),
      );

  // ---------------------------------------------------------------------------
  // Account Google Drive
  // ---------------------------------------------------------------------------

  /// Stream reattivo degli account collegati ordinati per data di aggiunta.
  Stream<List<DriveAccountInfo>> watchAccounts() {
    final query = select(driveAccounts)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(toAccountInfo).toList());
  }

  /// Elenco degli account collegati.
  Future<List<DriveAccountInfo>> getAccounts() async {
    final query = select(driveAccounts)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(toAccountInfo).toList();
  }

  /// Recupera un account per ID, oppure `null` se assente.
  Future<DriveAccountInfo?> getAccountById(String id) async {
    final row = await (select(driveAccounts)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : toAccountInfo(row);
  }

  /// Recupera un account per email, oppure `null` se assente.
  Future<DriveAccountInfo?> getAccountByEmail(String email) async {
    final row = await (select(driveAccounts)
          ..where((t) => t.email.equals(email)))
        .getSingleOrNull();
    return row == null ? null : toAccountInfo(row);
  }

  /// Inserisce o aggiorna un account Google Drive.
  Future<void> upsertAccount(DriveAccountInfo account) {
    return into(driveAccounts).insertOnConflictUpdate(
      DriveAccountsCompanion.insert(
        id: account.id,
        email: account.email,
        displayName: Value(account.displayName),
        photoUrl: Value(account.photoUrl),
        needsReauth: Value(account.needsReauth),
        createdAt: account.createdAt.toUtc(),
      ),
    );
  }

  /// Aggiorna il flag di riautenticazione richiesta su un account.
  Future<int> setAccountNeedsReauth(String id, bool needsReauth) {
    return (update(driveAccounts)..where((t) => t.id.equals(id))).write(
      DriveAccountsCompanion(needsReauth: Value(needsReauth)),
    );
  }

  /// Elimina un account e, in cascata, coppie, entry, conflitti, run e log.
  Future<int> deleteAccount(String id) {
    return (delete(driveAccounts)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Coppie di sincronizzazione
  // ---------------------------------------------------------------------------

  /// Stream reattivo delle coppie arricchite con l'email dell'account.
  Stream<List<SyncPairConfig>> watchPairs() {
    final query = select(syncPairs).join([
      leftOuterJoin(
        driveAccounts,
        driveAccounts.id.equalsExp(syncPairs.accountId),
      ),
    ])
      ..orderBy([OrderingTerm.asc(syncPairs.createdAt)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        final pair = row.readTable(syncPairs);
        final account = row.readTableOrNull(driveAccounts);
        return toPairConfig(pair, accountEmail: account?.email ?? '');
      }).toList();
    });
  }

  /// Stream reattivo di una singola coppia.
  Stream<SyncPairConfig?> watchPairById(String id) {
    final query = select(syncPairs).join([
      leftOuterJoin(
        driveAccounts,
        driveAccounts.id.equalsExp(syncPairs.accountId),
      ),
    ])
      ..where(syncPairs.id.equals(id));

    return query.watchSingleOrNull().map((row) {
      if (row == null) return null;
      final pair = row.readTable(syncPairs);
      final account = row.readTableOrNull(driveAccounts);
      return toPairConfig(pair, accountEmail: account?.email ?? '');
    });
  }

  /// Elenco di tutte le coppie configurate.
  Future<List<SyncPairConfig>> getPairs() async {
    final query = select(syncPairs).join([
      leftOuterJoin(
        driveAccounts,
        driveAccounts.id.equalsExp(syncPairs.accountId),
      ),
    ])
      ..orderBy([OrderingTerm.asc(syncPairs.createdAt)]);

    final rows = await query.get();
    return rows.map((row) {
      final pair = row.readTable(syncPairs);
      final account = row.readTableOrNull(driveAccounts);
      return toPairConfig(pair, accountEmail: account?.email ?? '');
    }).toList();
  }

  /// Elenco delle sole coppie abilitate.
  Future<List<SyncPairConfig>> getEnabledPairs() async {
    final query = select(syncPairs).join([
      leftOuterJoin(
        driveAccounts,
        driveAccounts.id.equalsExp(syncPairs.accountId),
      ),
    ])
      ..where(syncPairs.enabled.equals(true))
      ..orderBy([OrderingTerm.asc(syncPairs.createdAt)]);

    final rows = await query.get();
    return rows.map((row) {
      final pair = row.readTable(syncPairs);
      final account = row.readTableOrNull(driveAccounts);
      return toPairConfig(pair, accountEmail: account?.email ?? '');
    }).toList();
  }

  /// Recupera una coppia per ID, oppure `null` se assente.
  Future<SyncPairConfig?> getPairById(String id) async {
    final query = select(syncPairs).join([
      leftOuterJoin(
        driveAccounts,
        driveAccounts.id.equalsExp(syncPairs.accountId),
      ),
    ])
      ..where(syncPairs.id.equals(id));

    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final pair = row.readTable(syncPairs);
    final account = row.readTableOrNull(driveAccounts);
    return toPairConfig(pair, accountEmail: account?.email ?? '');
  }

  /// Inserisce o aggiorna una coppia di sincronizzazione.
  Future<void> upsertPair(SyncPairConfig pair) {
    return into(syncPairs).insertOnConflictUpdate(
      SyncPairsCompanion.insert(
        id: pair.id,
        accountId: pair.accountId,
        name: pair.name,
        localPath: pair.localPath,
        driveFolderId: pair.driveFolderId,
        driveFolderName: pair.driveFolderName,
        mode: pair.mode.name,
        conflictStrategy: pair.conflictStrategy.name,
        filterJson: jsonEncode(pair.filter.toJson()),
        constraintsJson: jsonEncode(pair.constraints.toJson()),
        enabled: Value(pair.enabled),
        startPageToken: Value(pair.startPageToken),
        lastSyncAt: Value(pair.lastSyncAt?.toUtc()),
        lastStatus: Value(pair.lastStatus?.name),
        lastError: Value(pair.lastError),
        createdAt: pair.createdAt.toUtc(),
        updatedAt: pair.updatedAt.toUtc(),
      ),
    );
  }

  /// Abilita o disabilita una coppia.
  Future<int> setPairEnabled(String id, bool enabled) {
    return (update(syncPairs)..where((t) => t.id.equals(id))).write(
      SyncPairsCompanion(
        enabled: Value(enabled),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Aggiorna stato, token incrementale ed eventuale errore dell'ultima sync.
  Future<int> updatePairSyncState({
    required String pairId,
    String? startPageToken,
    bool updateStartPageToken = false,
    DateTime? lastSyncAt,
    SyncRunStatus? lastStatus,
    String? lastError,
    bool clearLastError = false,
  }) {
    return (update(syncPairs)..where((t) => t.id.equals(pairId))).write(
      SyncPairsCompanion(
        startPageToken: updateStartPageToken
            ? Value(startPageToken)
            : const Value.absent(),
        lastSyncAt: lastSyncAt != null
            ? Value(lastSyncAt.toUtc())
            : const Value.absent(),
        lastStatus:
            lastStatus != null ? Value(lastStatus.name) : const Value.absent(),
        lastError: clearLastError
            ? const Value(null)
            : (lastError != null ? Value(lastError) : const Value.absent()),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Elimina una coppia e tutti i dati correlati in cascata.
  Future<int> deletePair(String id) {
    return (delete(syncPairs)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Entry di stato base (a 3 vie)
  // ---------------------------------------------------------------------------

  /// Stream reattivo delle entry tracciate per una coppia.
  Stream<List<SyncEntryRecord>> watchEntriesForPair(String pairId) {
    final query = select(syncEntries)
      ..where((t) => t.pairId.equals(pairId))
      ..orderBy([(t) => OrderingTerm.asc(t.relativePath)]);
    return query.watch().map((rows) => rows.map(toEntryRecord).toList());
  }

  /// Tutte le entry di base tracciate per una coppia.
  Future<List<SyncEntryRecord>> getEntriesForPair(String pairId) async {
    final query = select(syncEntries)
      ..where((t) => t.pairId.equals(pairId))
      ..orderBy([(t) => OrderingTerm.asc(t.relativePath)]);
    final rows = await query.get();
    return rows.map(toEntryRecord).toList();
  }

  /// Recupera una singola entry di base tramite coppia e percorso relativo.
  Future<SyncEntryRecord?> getEntry(String pairId, String relativePath) async {
    final row = await (select(syncEntries)
          ..where(
            (t) =>
                t.pairId.equals(pairId) & t.relativePath.equals(relativePath),
          ))
        .getSingleOrNull();
    return row == null ? null : toEntryRecord(row);
  }

  /// Inserisce o aggiorna una singola entry di base.
  Future<void> upsertEntry(SyncEntryRecord entry) {
    return into(syncEntries).insert(
      _entryCompanion(entry),
      onConflict: DoUpdate(
        (_) => _entryCompanion(entry),
        target: [syncEntries.pairId, syncEntries.relativePath],
      ),
    );
  }

  /// Inserisce o aggiorna più entry di base in un'unica transazione batch.
  Future<void> upsertEntries(List<SyncEntryRecord> entries) async {
    if (entries.isEmpty) return;
    await batch((b) {
      for (final entry in entries) {
        final companion = _entryCompanion(entry);
        b.insert(
          syncEntries,
          companion,
          onConflict: DoUpdate(
            (_) => companion,
            target: [syncEntries.pairId, syncEntries.relativePath],
          ),
        );
      }
    });
  }

  /// Segna un'entry come eliminata in locale senza rimuovere il record di base.
  Future<int> markEntryLocalDeleted(
    String pairId,
    String relativePath, {
    bool deleted = true,
  }) {
    return (update(syncEntries)
          ..where(
            (t) =>
                t.pairId.equals(pairId) & t.relativePath.equals(relativePath),
          ))
        .write(SyncEntriesCompanion(localDeleted: Value(deleted)));
  }

  /// Segna un'entry come eliminata su Drive senza rimuovere il record di base.
  Future<int> markEntryRemoteDeleted(
    String pairId,
    String relativePath, {
    bool deleted = true,
  }) {
    return (update(syncEntries)
          ..where(
            (t) =>
                t.pairId.equals(pairId) & t.relativePath.equals(relativePath),
          ))
        .write(SyncEntriesCompanion(remoteDeleted: Value(deleted)));
  }

  /// Rimuove una singola entry di base.
  Future<int> deleteEntry(String pairId, String relativePath) {
    return (delete(syncEntries)
          ..where(
            (t) =>
                t.pairId.equals(pairId) & t.relativePath.equals(relativePath),
          ))
        .go();
  }

  /// Svuota tutto lo stato base di una coppia.
  Future<int> clearEntriesForPair(String pairId) {
    return (delete(syncEntries)..where((t) => t.pairId.equals(pairId))).go();
  }

  SyncEntriesCompanion _entryCompanion(SyncEntryRecord entry) {
    return SyncEntriesCompanion.insert(
      pairId: entry.pairId,
      relativePath: entry.relativePath,
      driveFileId: Value(entry.driveFileId),
      isDir: Value(entry.isDir),
      baseLocalSize: Value(entry.baseLocalSize),
      baseLocalModifiedMs: Value(entry.baseLocalModifiedMs),
      baseLocalMd5: Value(entry.baseLocalMd5),
      baseRemoteId: Value(entry.baseRemoteId),
      baseRemoteMd5: Value(entry.baseRemoteMd5),
      baseRemoteVersion: Value(entry.baseRemoteVersion?.toString()),
      baseRemoteModifiedMs: Value(entry.baseRemoteModifiedMs),
      localDeleted: Value(entry.localDeleted),
      remoteDeleted: Value(entry.remoteDeleted),
      lastSyncedAt: Value(entry.lastSyncedAt.toUtc()),
    );
  }

  // ---------------------------------------------------------------------------
  // Conflitti
  // ---------------------------------------------------------------------------

  /// Stream reattivo dei conflitti ancora aperti (globali o per singola coppia).
  Stream<List<SyncConflictItem>> watchOpenConflicts({String? pairId}) {
    final query = select(syncConflicts)
      ..where((t) {
        final isOpen = t.status.equals('open');
        return pairId == null ? isOpen : (isOpen & t.pairId.equals(pairId));
      })
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(toConflictItem).toList());
  }

  /// Elenco dei conflitti ancora aperti (globali o per singola coppia).
  Future<List<SyncConflictItem>> getOpenConflicts({String? pairId}) async {
    final query = select(syncConflicts)
      ..where((t) {
        final isOpen = t.status.equals('open');
        return pairId == null ? isOpen : (isOpen & t.pairId.equals(pairId));
      })
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(toConflictItem).toList();
  }

  /// Registra un nuovo conflitto aperto e restituisce il suo ID.
  Future<int> insertConflict({
    required String pairId,
    required String relativePath,
    int? localSize,
    int? localModifiedMs,
    String? localMd5,
    String? remoteFileId,
    int? remoteSize,
    int? remoteModifiedMs,
    String? remoteMd5,
    DateTime? createdAt,
  }) {
    return into(syncConflicts).insert(
      SyncConflictsCompanion.insert(
        pairId: pairId,
        relativePath: relativePath,
        localSize: Value(localSize),
        localModifiedMs: Value(localModifiedMs),
        localMd5: Value(localMd5),
        remoteFileId: Value(remoteFileId),
        remoteSize: Value(remoteSize),
        remoteModifiedMs: Value(remoteModifiedMs),
        remoteMd5: Value(remoteMd5),
        status: const Value('open'),
        createdAt: (createdAt ?? DateTime.now()).toUtc(),
      ),
    );
  }

  /// Aggiorna lo stato di un conflitto (es. `resolved`, `ignored`, `keepBoth`).
  Future<int> resolveConflict(int id, {String status = 'resolved'}) {
    return (update(syncConflicts)..where((t) => t.id.equals(id))).write(
      SyncConflictsCompanion(status: Value(status)),
    );
  }

  /// Elimina tutti i conflitti di una coppia.
  Future<int> deleteConflictsForPair(String pairId) {
    return (delete(syncConflicts)..where((t) => t.pairId.equals(pairId))).go();
  }

  // ---------------------------------------------------------------------------
  // Esecuzioni (run) e retention
  // ---------------------------------------------------------------------------

  /// Stream reattivo delle esecuzioni di una coppia, dalla più recente.
  Stream<List<SyncRunSummary>> watchRunsForPair(
    String pairId, {
    int limit = 50,
  }) {
    final query = select(syncRuns)
      ..where((t) => t.pairId.equals(pairId))
      ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(toRunSummary).toList());
  }

  /// Stream reattivo delle esecuzioni più recenti di tutte le coppie.
  Stream<List<SyncRunSummary>> watchRecentRuns({int limit = 50}) {
    final query = select(syncRuns)
      ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(toRunSummary).toList());
  }

  /// Elenco delle esecuzioni di una coppia, dalla più recente.
  Future<List<SyncRunSummary>> getRunsForPair(
    String pairId, {
    int limit = 50,
  }) async {
    final query = select(syncRuns)
      ..where((t) => t.pairId.equals(pairId))
      ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
      ..limit(limit);
    final rows = await query.get();
    return rows.map(toRunSummary).toList();
  }

  /// Recupera il riepilogo di una singola esecuzione.
  Future<SyncRunSummary?> getRunById(int id) async {
    final row = await (select(syncRuns)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : toRunSummary(row);
  }

  /// Crea una nuova esecuzione in stato `running` e restituisce il suo ID.
  Future<int> createRun({
    required String pairId,
    bool isDryRun = false,
    DateTime? startedAt,
  }) {
    return into(syncRuns).insert(
      SyncRunsCompanion.insert(
        pairId: pairId,
        startedAt: (startedAt ?? DateTime.now()).toUtc(),
        status: SyncRunStatus.running.name,
        isDryRun: Value(isDryRun),
      ),
    );
  }

  /// Chiude un'esecuzione aggiornando esito finale e contatori.
  Future<int> finishRun({
    required int runId,
    required SyncRunStatus status,
    DateTime? finishedAt,
    int uploaded = 0,
    int downloaded = 0,
    int deleted = 0,
    int skipped = 0,
    int conflicts = 0,
    int errors = 0,
    int bytesUp = 0,
    int bytesDown = 0,
    String? errorSummary,
  }) {
    return (update(syncRuns)..where((t) => t.id.equals(runId))).write(
      SyncRunsCompanion(
        finishedAt: Value((finishedAt ?? DateTime.now()).toUtc()),
        status: Value(status.name),
        uploaded: Value(uploaded),
        downloaded: Value(downloaded),
        deleted: Value(deleted),
        skipped: Value(skipped),
        conflicts: Value(conflicts),
        errors: Value(errors),
        bytesUp: Value(bytesUp),
        bytesDown: Value(bytesDown),
        errorSummary: Value(errorSummary),
      ),
    );
  }

  /// Applica la retention eliminando le run concluse più vecchie di [keepDays]
  /// giorni o eccedenti [keepPerPair] per coppia (i log spariscono via cascade).
  Future<int> pruneOldRuns({int keepPerPair = 50, int keepDays = 30}) async {
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: keepDays));
    final runningStatus = SyncRunStatus.running.name;

    return transaction(() async {
      // 1. Elimina tutte le run concluse oltre la soglia temporale.
      var removed = await (delete(syncRuns)
            ..where(
              (t) =>
                  t.status.equals(runningStatus).not() &
                  t.startedAt.isSmallerThanValue(cutoff),
            ))
          .go();

      // 2. Per ogni coppia, mantiene al massimo `keepPerPair` run concluse.
      final pairRows = await select(syncPairs).get();
      for (final pair in pairRows) {
        final runs = await (select(syncRuns)
              ..where(
                (t) =>
                    t.pairId.equals(pair.id) &
                    t.status.equals(runningStatus).not(),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
            .get();

        if (runs.length <= keepPerPair) continue;
        final toDeleteIds =
            runs.skip(keepPerPair).map((r) => r.id).toList(growable: false);
        removed += await (delete(syncRuns)
              ..where((t) => t.id.isIn(toDeleteIds)))
            .go();
      }

      return removed;
    });
  }

  // ---------------------------------------------------------------------------
  // Log delle esecuzioni
  // ---------------------------------------------------------------------------

  /// Stream reattivo dei log di un'esecuzione in ordine cronologico.
  Stream<List<SyncLog>> watchLogsForRun(int runId) {
    final query = select(syncLogs)
      ..where((t) => t.runId.equals(runId))
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    return query.watch();
  }

  /// Elenco dei log di un'esecuzione in ordine cronologico.
  Future<List<SyncLog>> getLogsForRun(int runId) {
    final query = select(syncLogs)
      ..where((t) => t.runId.equals(runId))
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    return query.get();
  }

  /// Aggiunge una singola riga di log a un'esecuzione.
  Future<int> insertLog({
    required int runId,
    required String level,
    String? path,
    String? action,
    required String message,
    DateTime? createdAt,
  }) {
    return into(syncLogs).insert(
      SyncLogsCompanion.insert(
        runId: runId,
        level: level,
        path: Value(path),
        action: Value(action),
        message: message,
        createdAt: (createdAt ?? DateTime.now()).toUtc(),
      ),
    );
  }

  /// Inserisce più righe di log in batch.
  Future<void> insertLogs(List<SyncLogsCompanion> entries) async {
    if (entries.isEmpty) return;
    await batch((b) => b.insertAll(syncLogs, entries));
  }

  // ---------------------------------------------------------------------------
  // Helper di conversione verso i modelli di dominio
  // ---------------------------------------------------------------------------

  /// Converte una riga [DriveAccount] in [DriveAccountInfo].
  static DriveAccountInfo toAccountInfo(DriveAccount row) => DriveAccountInfo(
        id: row.id,
        email: row.email,
        displayName: row.displayName,
        photoUrl: row.photoUrl,
        needsReauth: row.needsReauth,
        createdAt: row.createdAt,
      );

  /// Converte una riga [SyncPair] in [SyncPairConfig].
  static SyncPairConfig toPairConfig(
    SyncPair row, {
    String accountEmail = '',
  }) =>
      SyncPairConfig(
        id: row.id,
        accountId: row.accountId,
        accountEmail: accountEmail,
        name: row.name,
        localPath: row.localPath,
        driveFolderId: row.driveFolderId,
        driveFolderName: row.driveFolderName,
        mode: _parseEnum(SyncMode.values, row.mode, SyncMode.twoWay),
        conflictStrategy: _parseEnum(
          ConflictStrategy.values,
          row.conflictStrategy,
          ConflictStrategy.keepBoth,
        ),
        filter: SyncFilter.fromJson(_decodeJsonMap(row.filterJson)),
        constraints:
            SyncConstraints.fromJson(_decodeJsonMap(row.constraintsJson)),
        enabled: row.enabled,
        startPageToken: row.startPageToken,
        lastSyncAt: row.lastSyncAt,
        lastStatus: row.lastStatus == null
            ? null
            : _parseEnum(
                SyncRunStatus.values,
                row.lastStatus!,
                SyncRunStatus.completedWithWarnings,
              ),
        lastError: row.lastError,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  /// Converte una riga [SyncEntry] in [SyncEntryRecord].
  static SyncEntryRecord toEntryRecord(SyncEntry row) => SyncEntryRecord(
        pairId: row.pairId,
        relativePath: row.relativePath,
        driveFileId: row.driveFileId,
        isDir: row.isDir,
        baseLocalSize: row.baseLocalSize,
        baseLocalModifiedMs: row.baseLocalModifiedMs,
        baseLocalMd5: row.baseLocalMd5,
        baseRemoteId: row.baseRemoteId,
        baseRemoteMd5: row.baseRemoteMd5,
        baseRemoteVersion: row.baseRemoteVersion == null
            ? null
            : int.tryParse(row.baseRemoteVersion!),
        baseRemoteModifiedMs: row.baseRemoteModifiedMs,
        localDeleted: row.localDeleted,
        remoteDeleted: row.remoteDeleted,
        lastSyncedAt: row.lastSyncedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );

  /// Converte una riga [SyncConflict] in [SyncConflictItem].
  static SyncConflictItem toConflictItem(SyncConflict row) => SyncConflictItem(
        id: row.id.toString(),
        pairId: row.pairId,
        relativePath: row.relativePath,
        localSize: row.localSize,
        localModifiedMs: row.localModifiedMs,
        localMd5: row.localMd5,
        remoteFileId: row.remoteFileId,
        remoteSize: row.remoteSize,
        remoteModifiedMs: row.remoteModifiedMs,
        remoteMd5: row.remoteMd5,
        status: row.status,
        createdAt: row.createdAt,
      );

  /// Converte una riga [SyncRun] in [SyncRunSummary].
  static SyncRunSummary toRunSummary(SyncRun row) => SyncRunSummary(
        runId: row.id.toString(),
        pairId: row.pairId,
        startedAt: row.startedAt,
        finishedAt: row.finishedAt,
        status: _parseEnum(
          SyncRunStatus.values,
          row.status,
          SyncRunStatus.failed,
        ),
        isDryRun: row.isDryRun,
        uploaded: row.uploaded,
        downloaded: row.downloaded,
        deleted: row.deleted,
        skipped: row.skipped,
        conflicts: row.conflicts,
        errors: row.errors,
        bytesUp: row.bytesUp,
        bytesDown: row.bytesDown,
        errorSummary: row.errorSummary,
      );
}

T _parseEnum<T extends Enum>(List<T> values, String name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}

Map<String, dynamic> _decodeJsonMap(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } on FormatException {
    // Fallback sicuro ai valori di default in caso di JSON corrotto.
  }
  return const {};
}
