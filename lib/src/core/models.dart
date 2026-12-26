import 'result.dart';

/// Modalità di sincronizzazione supportate da una coppia locale ↔ Google Drive.
enum SyncMode {
  twoWay,
  uploadOnly,
  uploadThenDelete,
  downloadOnly,
  downloadThenDelete,
  uploadMirror,
  downloadMirror,
}

/// Proprietà descrittive e comportamentali di [SyncMode].
extension SyncModeX on SyncMode {
  /// Etichetta breve per la UI.
  String get label => switch (this) {
        SyncMode.twoWay => 'Bidirezionale',
        SyncMode.uploadOnly => 'Solo caricamento',
        SyncMode.uploadThenDelete => 'Carica e rimuovi locale',
        SyncMode.downloadOnly => 'Solo scaricamento',
        SyncMode.downloadThenDelete => 'Scarica e rimuovi remoto',
        SyncMode.uploadMirror => 'Mirror verso Drive',
        SyncMode.downloadMirror => 'Mirror verso dispositivo',
      };

  /// Descrizione sintetica del comportamento.
  String get description => switch (this) {
        SyncMode.twoWay =>
          'Mantiene allineate entrambe le cartelle propagando creazioni, modifiche ed eliminazioni.',
        SyncMode.uploadOnly =>
          'Carica i file nuovi o modificati dal dispositivo verso Drive senza eliminare nulla.',
        SyncMode.uploadThenDelete =>
          'Carica i file su Drive e, a verifica MD5 riuscita, rimuove la copia locale.',
        SyncMode.downloadOnly =>
          'Scarica i file nuovi o modificati da Drive verso il dispositivo senza eliminare nulla.',
        SyncMode.downloadThenDelete =>
          'Scarica i file sul dispositivo e, a verifica MD5 riuscita, rimuove la copia su Drive.',
        SyncMode.uploadMirror =>
          'Rende Drive una copia esatta della cartella locale, eliminando su Drive ciò che non esiste in locale.',
        SyncMode.downloadMirror =>
          'Rende la cartella locale una copia esatta di Drive, eliminando in locale ciò che non esiste su Drive.',
      };

  /// Indica se la modalità può caricare file su Drive.
  bool get uploads => switch (this) {
        SyncMode.twoWay ||
        SyncMode.uploadOnly ||
        SyncMode.uploadThenDelete ||
        SyncMode.uploadMirror =>
          true,
        SyncMode.downloadOnly ||
        SyncMode.downloadThenDelete ||
        SyncMode.downloadMirror =>
          false,
      };

  /// Indica se la modalità può scaricare file sul dispositivo.
  bool get downloads => switch (this) {
        SyncMode.twoWay ||
        SyncMode.downloadOnly ||
        SyncMode.downloadThenDelete ||
        SyncMode.downloadMirror =>
          true,
        SyncMode.uploadOnly ||
        SyncMode.uploadThenDelete ||
        SyncMode.uploadMirror =>
          false,
      };

  /// Indica se il file locale viene eliminato dopo l'upload verificato.
  bool get deletesLocalAfterUpload => this == SyncMode.uploadThenDelete;

  /// Indica se il file remoto viene eliminato dopo il download verificato.
  bool get deletesRemoteAfterDownload => this == SyncMode.downloadThenDelete;

  /// Indica se Drive viene allineato eliminando i file remoti extra.
  bool get mirrorsToRemote => this == SyncMode.uploadMirror;

  /// Indica se il dispositivo viene allineato eliminando i file locali extra.
  bool get mirrorsToLocal => this == SyncMode.downloadMirror;
}

/// Strategia applicata quando un file è modificato su entrambi i lati.
enum ConflictStrategy {
  keepBoth,
  keepNewest,
  keepLargest,
  skip,
  ask,
}

/// Descrizioni di [ConflictStrategy] per la UI.
extension ConflictStrategyX on ConflictStrategy {
  /// Etichetta breve per la UI.
  String get label => switch (this) {
        ConflictStrategy.keepBoth => 'Mantieni entrambi',
        ConflictStrategy.keepNewest => 'Mantieni il più recente',
        ConflictStrategy.keepLargest => 'Mantieni il più grande',
        ConflictStrategy.skip => 'Salta',
        ConflictStrategy.ask => 'Chiedi ogni volta',
      };

  /// Spiegazione del comportamento in caso di conflitto.
  String get description => switch (this) {
        ConflictStrategy.keepBoth =>
          'Rinomina una delle due copie con data e ora e sincronizza entrambe senza perdere dati.',
        ConflictStrategy.keepNewest =>
          'Sovrascrive la versione con timestamp di modifica precedente.',
        ConflictStrategy.keepLargest =>
          'Sovrascrive la versione con dimensione inferiore.',
        ConflictStrategy.skip =>
          'Lascia entrambi i file invariati fino al prossimo intervento.',
        ConflictStrategy.ask =>
          'Registra il conflitto nella coda in attesa di una scelta manuale.',
      };
}

/// Stato finale o corrente di un'esecuzione di sincronizzazione.
enum SyncRunStatus {
  running,
  completed,
  completedWithWarnings,
  failed,
  cancelled,
  abortedKillSwitch,
}

/// Tipo di azione prodotta dal pianificatore di sincronizzazione.
enum SyncActionType {
  upload,
  download,
  deleteLocal,
  deleteRemote,
  renameRemote,
  renameLocal,
  conflict,
  skip,
  recordBase,
  collision,
}

/// Stato della connessione di rete rilevato sul dispositivo.
enum NetworkState {
  offline,
  wifi,
  cellular,
  unknown,
}

/// Regole di inclusione ed esclusione file applicate a una coppia.
class SyncFilter {
  const SyncFilter({
    this.includePatterns = const [],
    this.excludePatterns = const [],
    this.includeExtensions = const [],
    this.excludeExtensions = const [],
    this.minSizeBytes,
    this.maxSizeBytes,
    this.skipHidden = true,
    this.respectNomedia = true,
    this.skipGoogleDocs = true,
  });

  /// Pattern glob (o regex con prefisso `re:`) inclusi esplicitamente.
  final List<String> includePatterns;

  /// Pattern glob (o regex con prefisso `re:`) esclusi.
  final List<String> excludePatterns;

  /// Estensioni incluse (case-insensitive, senza punto iniziale).
  final List<String> includeExtensions;

  /// Estensioni escluse (case-insensitive, senza punto iniziale).
  final List<String> excludeExtensions;

  /// Dimensione minima dei file in byte (inclusiva).
  final int? minSizeBytes;

  /// Dimensione massima dei file in byte (inclusiva).
  final int? maxSizeBytes;

  /// Se vero, esclude file e cartelle che iniziano con `.`.
  final bool skipHidden;

  /// Se vero, rispetta i file marker `.nomedia` nelle cartelle locali.
  final bool respectNomedia;

  /// Se vero, esclude i documenti nativi Google Docs/Sheets/Slides.
  final bool skipGoogleDocs;

  /// Serializza il filtro in mappa JSON.
  Map<String, dynamic> toJson() => {
        'includePatterns': includePatterns,
        'excludePatterns': excludePatterns,
        'includeExtensions': includeExtensions,
        'excludeExtensions': excludeExtensions,
        'minSizeBytes': minSizeBytes,
        'maxSizeBytes': maxSizeBytes,
        'skipHidden': skipHidden,
        'respectNomedia': respectNomedia,
        'skipGoogleDocs': skipGoogleDocs,
      };

  /// Deserializza il filtro da mappa JSON con fallback sicuri sui default.
  factory SyncFilter.fromJson(Map<String, dynamic> json) => SyncFilter(
        includePatterns: _stringList(json['includePatterns']),
        excludePatterns: _stringList(json['excludePatterns']),
        includeExtensions: _stringList(json['includeExtensions']),
        excludeExtensions: _stringList(json['excludeExtensions']),
        minSizeBytes: (json['minSizeBytes'] as num?)?.toInt(),
        maxSizeBytes: (json['maxSizeBytes'] as num?)?.toInt(),
        skipHidden: (json['skipHidden'] as bool?) ?? true,
        respectNomedia: (json['respectNomedia'] as bool?) ?? true,
        skipGoogleDocs: (json['skipGoogleDocs'] as bool?) ?? true,
      );

  /// Ritorna una copia modificata solo nei campi indicati.
  SyncFilter copyWith({
    List<String>? includePatterns,
    List<String>? excludePatterns,
    List<String>? includeExtensions,
    List<String>? excludeExtensions,
    int? minSizeBytes,
    bool clearMinSizeBytes = false,
    int? maxSizeBytes,
    bool clearMaxSizeBytes = false,
    bool? skipHidden,
    bool? respectNomedia,
    bool? skipGoogleDocs,
  }) =>
      SyncFilter(
        includePatterns: includePatterns ?? this.includePatterns,
        excludePatterns: excludePatterns ?? this.excludePatterns,
        includeExtensions: includeExtensions ?? this.includeExtensions,
        excludeExtensions: excludeExtensions ?? this.excludeExtensions,
        minSizeBytes:
            clearMinSizeBytes ? null : (minSizeBytes ?? this.minSizeBytes),
        maxSizeBytes:
            clearMaxSizeBytes ? null : (maxSizeBytes ?? this.maxSizeBytes),
        skipHidden: skipHidden ?? this.skipHidden,
        respectNomedia: respectNomedia ?? this.respectNomedia,
        skipGoogleDocs: skipGoogleDocs ?? this.skipGoogleDocs,
      );
}

/// Vincoli operativi e protezioni anti-cancellazione per una coppia.
class SyncConstraints {
  const SyncConstraints({
    this.wifiOnly = true,
    this.chargingOnly = false,
    this.minBatteryPercent = 20,
    this.intervalMinutes = 60,
    this.useLocalTrash = true,
    this.trashRetentionDays = 30,
    this.maxDeleteCount = 25,
    this.maxDeletePercent = 0.5,
  });

  final bool wifiOnly;
  final bool chargingOnly;
  final int minBatteryPercent;
  final int intervalMinutes;
  final bool useLocalTrash;
  final int trashRetentionDays;

  /// Soglia assoluta di eliminazioni oltre cui interviene il kill switch.
  final int maxDeleteCount;

  /// Soglia percentuale (0.0-1.0) di eliminazioni oltre cui interviene il kill switch.
  final double maxDeletePercent;

  /// Serializza i vincoli in mappa JSON.
  Map<String, dynamic> toJson() => {
        'wifiOnly': wifiOnly,
        'chargingOnly': chargingOnly,
        'minBatteryPercent': minBatteryPercent,
        'intervalMinutes': intervalMinutes,
        'useLocalTrash': useLocalTrash,
        'trashRetentionDays': trashRetentionDays,
        'maxDeleteCount': maxDeleteCount,
        'maxDeletePercent': maxDeletePercent,
      };

  /// Deserializza i vincoli da mappa JSON con fallback sicuri sui default.
  factory SyncConstraints.fromJson(Map<String, dynamic> json) =>
      SyncConstraints(
        wifiOnly: (json['wifiOnly'] as bool?) ?? true,
        chargingOnly: (json['chargingOnly'] as bool?) ?? false,
        minBatteryPercent: (json['minBatteryPercent'] as num?)?.toInt() ?? 20,
        intervalMinutes: (json['intervalMinutes'] as num?)?.toInt() ?? 60,
        useLocalTrash: (json['useLocalTrash'] as bool?) ?? true,
        trashRetentionDays: (json['trashRetentionDays'] as num?)?.toInt() ?? 30,
        maxDeleteCount: (json['maxDeleteCount'] as num?)?.toInt() ?? 25,
        maxDeletePercent: (json['maxDeletePercent'] as num?)?.toDouble() ?? 0.5,
      );

  /// Ritorna una copia modificata solo nei campi indicati.
  SyncConstraints copyWith({
    bool? wifiOnly,
    bool? chargingOnly,
    int? minBatteryPercent,
    int? intervalMinutes,
    bool? useLocalTrash,
    int? trashRetentionDays,
    int? maxDeleteCount,
    double? maxDeletePercent,
  }) =>
      SyncConstraints(
        wifiOnly: wifiOnly ?? this.wifiOnly,
        chargingOnly: chargingOnly ?? this.chargingOnly,
        minBatteryPercent: minBatteryPercent ?? this.minBatteryPercent,
        intervalMinutes: intervalMinutes ?? this.intervalMinutes,
        useLocalTrash: useLocalTrash ?? this.useLocalTrash,
        trashRetentionDays: trashRetentionDays ?? this.trashRetentionDays,
        maxDeleteCount: maxDeleteCount ?? this.maxDeleteCount,
        maxDeletePercent: maxDeletePercent ?? this.maxDeletePercent,
      );
}

/// Configurazione persistita di una coppia cartella locale ↔ cartella Drive.
class SyncPairConfig {
  const SyncPairConfig({
    required this.id,
    required this.accountId,
    required this.accountEmail,
    required this.name,
    required this.localPath,
    required this.driveFolderId,
    required this.driveFolderName,
    this.mode = SyncMode.twoWay,
    this.conflictStrategy = ConflictStrategy.keepBoth,
    this.filter = const SyncFilter(),
    this.constraints = const SyncConstraints(),
    this.enabled = true,
    this.startPageToken,
    this.lastSyncAt,
    this.lastStatus,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String accountId;
  final String accountEmail;
  final String name;
  final String localPath;
  final String driveFolderId;
  final String driveFolderName;
  final SyncMode mode;
  final ConflictStrategy conflictStrategy;
  final SyncFilter filter;
  final SyncConstraints constraints;
  final bool enabled;
  final String? startPageToken;
  final DateTime? lastSyncAt;
  final SyncRunStatus? lastStatus;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Ritorna una copia modificata solo nei campi indicati.
  SyncPairConfig copyWith({
    String? id,
    String? accountId,
    String? accountEmail,
    String? name,
    String? localPath,
    String? driveFolderId,
    String? driveFolderName,
    SyncMode? mode,
    ConflictStrategy? conflictStrategy,
    SyncFilter? filter,
    SyncConstraints? constraints,
    bool? enabled,
    String? startPageToken,
    bool clearStartPageToken = false,
    DateTime? lastSyncAt,
    SyncRunStatus? lastStatus,
    String? lastError,
    bool clearLastError = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      SyncPairConfig(
        id: id ?? this.id,
        accountId: accountId ?? this.accountId,
        accountEmail: accountEmail ?? this.accountEmail,
        name: name ?? this.name,
        localPath: localPath ?? this.localPath,
        driveFolderId: driveFolderId ?? this.driveFolderId,
        driveFolderName: driveFolderName ?? this.driveFolderName,
        mode: mode ?? this.mode,
        conflictStrategy: conflictStrategy ?? this.conflictStrategy,
        filter: filter ?? this.filter,
        constraints: constraints ?? this.constraints,
        enabled: enabled ?? this.enabled,
        startPageToken:
            clearStartPageToken ? null : (startPageToken ?? this.startPageToken),
        lastSyncAt: lastSyncAt ?? this.lastSyncAt,
        lastStatus: lastStatus ?? this.lastStatus,
        lastError: clearLastError ? null : (lastError ?? this.lastError),
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// Stato base separato a tre vie persistito dopo ogni sincronizzazione riuscita.
class SyncEntryRecord {
  const SyncEntryRecord({
    required this.pairId,
    required this.relativePath,
    this.driveFileId,
    this.isDir = false,
    this.baseLocalSize,
    this.baseLocalModifiedMs,
    this.baseLocalMd5,
    this.baseRemoteId,
    this.baseRemoteMd5,
    this.baseRemoteVersion,
    this.baseRemoteModifiedMs,
    this.localDeleted = false,
    this.remoteDeleted = false,
    required this.lastSyncedAt,
  });

  final String pairId;
  final String relativePath;
  final String? driveFileId;
  final bool isDir;
  final int? baseLocalSize;
  final int? baseLocalModifiedMs;
  final String? baseLocalMd5;
  final String? baseRemoteId;
  final String? baseRemoteMd5;
  final int? baseRemoteVersion;
  final int? baseRemoteModifiedMs;
  final bool localDeleted;
  final bool remoteDeleted;
  final DateTime lastSyncedAt;
}

/// Singola azione calcolata dal pianificatore.
class SyncAction {
  const SyncAction({
    required this.type,
    required this.relativePath,
    required this.reason,
    this.localSize,
    this.localModifiedMs,
    this.localMd5,
    this.remoteFileId,
    this.remoteSize,
    this.remoteModifiedMs,
    this.remoteMd5,
    this.remoteVersion,
    this.targetRelativePath,
    this.canTrashRemote = true,
  });

  final SyncActionType type;
  final String relativePath;
  final String reason;
  final int? localSize;
  final int? localModifiedMs;
  final String? localMd5;
  final String? remoteFileId;
  final int? remoteSize;
  final int? remoteModifiedMs;
  final String? remoteMd5;
  final int? remoteVersion;
  final String? targetRelativePath;
  final bool canTrashRemote;
}

/// Piano completo prodotto prima dell'esecuzione (o mostrato in dry-run).
class SyncPlan {
  const SyncPlan({
    required this.actions,
    this.warnings = const [],
    this.skippedExcluded = 0,
    this.abortedKillSwitch = false,
    this.killSwitchReason,
  });

  final List<SyncAction> actions;
  final List<String> warnings;
  final int skippedExcluded;
  final bool abortedKillSwitch;
  final String? killSwitchReason;

  List<SyncAction> get uploads =>
      actions.where((a) => a.type == SyncActionType.upload).toList();

  List<SyncAction> get downloads =>
      actions.where((a) => a.type == SyncActionType.download).toList();

  List<SyncAction> get deletionsLocal =>
      actions.where((a) => a.type == SyncActionType.deleteLocal).toList();

  List<SyncAction> get deletionsRemote =>
      actions.where((a) => a.type == SyncActionType.deleteRemote).toList();

  List<SyncAction> get conflicts =>
      actions.where((a) => a.type == SyncActionType.conflict).toList();

  List<SyncAction> get collisions =>
      actions.where((a) => a.type == SyncActionType.collision).toList();

  List<SyncAction> get recordBases =>
      actions.where((a) => a.type == SyncActionType.recordBase).toList();

  /// Vero se il piano non contiene azioni da eseguire.
  bool get isEmpty => actions.isEmpty;
}

/// Stato di avanzamento in tempo reale emesso durante un'esecuzione.
class SyncProgress {
  const SyncProgress({
    required this.pairId,
    required this.pairName,
    required this.phase,
    this.currentFile,
    this.doneFiles = 0,
    this.totalFiles = 0,
    this.bytesUp = 0,
    this.bytesDown = 0,
    this.isCancelled = false,
  });

  final String pairId;
  final String pairName;
  final String phase;
  final String? currentFile;
  final int doneFiles;
  final int totalFiles;
  final int bytesUp;
  final int bytesDown;
  final bool isCancelled;
}

/// Riepilogo storico di un'esecuzione di sincronizzazione.
class SyncRunSummary {
  const SyncRunSummary({
    required this.runId,
    required this.pairId,
    required this.startedAt,
    this.finishedAt,
    required this.status,
    this.isDryRun = false,
    this.uploaded = 0,
    this.downloaded = 0,
    this.deleted = 0,
    this.skipped = 0,
    this.conflicts = 0,
    this.errors = 0,
    this.bytesUp = 0,
    this.bytesDown = 0,
    this.errorSummary,
  });

  final String runId;
  final String pairId;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final SyncRunStatus status;
  final bool isDryRun;
  final int uploaded;
  final int downloaded;
  final int deleted;
  final int skipped;
  final int conflicts;
  final int errors;
  final int bytesUp;
  final int bytesDown;
  final String? errorSummary;
}

/// Conflitto persistito in attesa di risoluzione (strategia `ask` o manuale).
class SyncConflictItem {
  const SyncConflictItem({
    required this.id,
    required this.pairId,
    required this.relativePath,
    this.localSize,
    this.localModifiedMs,
    this.localMd5,
    this.remoteFileId,
    this.remoteSize,
    this.remoteModifiedMs,
    this.remoteMd5,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String pairId;
  final String relativePath;
  final int? localSize;
  final int? localModifiedMs;
  final String? localMd5;
  final String? remoteFileId;
  final int? remoteSize;
  final int? remoteModifiedMs;
  final String? remoteMd5;
  final String status;
  final DateTime createdAt;
}

/// Informazioni pubbliche di un account Google Drive collegato.
class DriveAccountInfo {
  const DriveAccountInfo({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.needsReauth = false,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool needsReauth;
  final DateTime createdAt;
}

/// Voce rilevata durante la scansione della cartella locale.
class LocalEntry {
  const LocalEntry({
    required this.relativePath,
    required this.isDir,
    required this.size,
    required this.modifiedMs,
    this.md5,
  });

  final String relativePath;
  final bool isDir;
  final int size;
  final int modifiedMs;

  /// Calcolato in modo lazy solo quando necessario.
  final String? md5;
}

/// Risultato della scansione locale con stato a tre vie sulla radice.
class LocalScanResult {
  const LocalScanResult({
    required this.rootState,
    this.entries = const [],
    this.nomediaDirs = const {},
    this.excludedPaths = const {},
    this.warnings = const [],
    this.error,
  });

  final ReadState rootState;
  final List<LocalEntry> entries;
  final Set<String> nomediaDirs;
  final Set<String> excludedPaths;
  final List<String> warnings;
  final String? error;
}

/// Voce rilevata durante la scansione della cartella Google Drive.
class RemoteEntry {
  const RemoteEntry({
    required this.id,
    required this.relativePath,
    required this.name,
    required this.isDir,
    required this.mimeType,
    required this.size,
    required this.modifiedMs,
    this.md5,
    this.version,
    this.headRevisionId,
    this.ownedByMe = true,
    this.canTrash = true,
    this.canEdit = true,
    this.trashed = false,
  });

  final String id;
  final String relativePath;
  final String name;
  final bool isDir;
  final String mimeType;
  final int size;
  final int modifiedMs;
  final String? md5;
  final int? version;
  final String? headRevisionId;
  final bool ownedByMe;
  final bool canTrash;
  final bool canEdit;
  final bool trashed;
}

/// Risultato della scansione remota con stato a tre vie sulla radice.
class RemoteScanResult {
  const RemoteScanResult({
    required this.rootState,
    this.entries = const [],
    this.warnings = const [],
    this.collisions = const [],
    this.error,
  });

  final ReadState rootState;
  final List<RemoteEntry> entries;
  final List<String> warnings;
  final List<String> collisions;
  final String? error;
}

List<String> _stringList(Object? raw) {
  if (raw is! List) return const [];
  return raw.whereType<String>().toList();
}
