/// Modelli, costanti ed eccezioni del client Google Drive.
library;

/// Ambito di sola lettura per Google Drive.
const String driveReadScope = 'https://www.googleapis.com/auth/drive.readonly';

/// Ambito completo di lettura e scrittura per Google Drive.
///
/// Necessario per operare su cartelle e file non creati dall'app (dove
/// `drive.file` non avrebbe visibilità).
const String driveWriteScope = 'https://www.googleapis.com/auth/drive';

/// Tipo MIME delle cartelle su Google Drive.
const String driveFolderMime = 'application/vnd.google-apps.folder';

/// Prefisso MIME dei documenti nativi di Google Workspace.
const String driveGoogleAppsMimePrefix = 'application/vnd.google-apps.';

/// Campi richiesti a Drive per file e cartelle.
const String driveItemFields =
    'id,name,mimeType,size,modifiedTime,md5Checksum,version,headRevisionId,'
    'ownedByMe,trashed,parents,capabilities(canTrash,canEdit)';

/// Eccezione sollevata durante le operazioni verso Google Drive.
class DriveException implements Exception {
  const DriveException(
    this.message, {
    this.statusCode,
    this.reason,
    this.isTimeout = false,
  });

  /// Codice di stato HTTP, se la risposta è arrivata dal server.
  final int? statusCode;

  /// Motivo restituito da Google Drive (es. `storageQuotaExceeded`).
  final String? reason;

  /// Descrizione leggibile dell'errore.
  final String message;

  /// Indica se l'errore è stato causato da un timeout di rete o connessione.
  final bool isTimeout;

  /// Vero se il server ha rifiutato il token d'accesso (HTTP 401).
  bool get isAuthError => statusCode == 401;

  /// Vero se è stato superato un limite di quota o di frequenza su HTTP 403.
  bool get isQuotaExceeded =>
      statusCode == 403 &&
      (reason == 'storageQuotaExceeded' ||
          reason == 'dailyLimitExceeded' ||
          reason == 'userRateLimitExceeded');

  /// Vero se lo spazio di archiviazione dell'account è esaurito.
  bool get isStorageQuotaExceeded => reason == 'storageQuotaExceeded';

  /// Vero se la risorsa richiesta non esiste (HTTP 404).
  bool get isNotFound => statusCode == 404;

  /// Vero se la risorsa o la sessione di caricamento è scaduta (HTTP 410).
  bool get isGone => statusCode == 410;

  /// Vero se conviene ritentare l'operazione con backoff esponenziale.
  ///
  /// Non si ritenta mai su `storageQuotaExceeded`, né su errori definitivi
  /// 4xx diversi da 429.
  bool get isRetryable {
    if (isStorageQuotaExceeded) return false;
    if (isTimeout) return true;
    final code = statusCode;
    if (code == null) return false;
    return code == 429 || (code >= 500 && code < 600);
  }

  @override
  String toString() {
    final parts = <String>[message];
    if (statusCode != null) parts.add('HTTP $statusCode');
    if (reason != null && reason!.isNotEmpty) parts.add(reason!);
    return 'DriveException(${parts.join(', ')})';
  }
}

/// Eccezione sollevata quando manca un'autorizzazione valida per Google Drive
/// e serve un intervento esplicito dell'utente (impostare `needsReauth`).
class DriveAuthRequiredException extends DriveException {
  const DriveAuthRequiredException([
    super.message = 'Autorizzazione Google Drive richiesta',
    String reason = 'authRequired',
  ]) : super(statusCode: 401, reason: reason);
}

/// Voce restituita dalle API v3 di Google Drive (file o cartella).
class DriveFolderEntry {
  const DriveFolderEntry({
    required this.id,
    required this.name,
    required this.mimeType,
    this.size,
    this.modifiedMs,
    this.md5,
    this.version,
    this.headRevisionId,
    this.ownedByMe = false,
    this.canTrash = false,
    this.canEdit = false,
    this.trashed = false,
    this.parents = const [],
  });

  factory DriveFolderEntry.fromJson(Map<String, Object?> json) {
    final capabilities = json['capabilities'];
    final capMap = capabilities is Map<String, Object?>
        ? capabilities
        : const <String, Object?>{};
    final modifiedRaw = json['modifiedTime'];
    final modified =
        modifiedRaw is String ? DateTime.tryParse(modifiedRaw) : null;
    final sizeRaw = json['size'];
    final size = switch (sizeRaw) {
      int value => value,
      String value => int.tryParse(value),
      _ => null,
    };
    final versionRaw = json['version'];
    final version = switch (versionRaw) {
      int value => value,
      String value => int.tryParse(value),
      _ => null,
    };
    final parentsRaw = json['parents'];
    final parents = parentsRaw is List
        ? parentsRaw.whereType<String>().toList(growable: false)
        : const <String>[];

    return DriveFolderEntry(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
      size: size,
      modifiedMs: modified?.millisecondsSinceEpoch,
      md5: json['md5Checksum'] as String?,
      version: version,
      headRevisionId: json['headRevisionId'] as String?,
      ownedByMe: json['ownedByMe'] == true,
      canTrash: capMap['canTrash'] == true,
      canEdit: capMap['canEdit'] == true,
      trashed: json['trashed'] == true,
      parents: parents,
    );
  }

  final String id;
  final String name;
  final String mimeType;
  final int? size;
  final int? modifiedMs;
  final String? md5;
  final int? version;
  final String? headRevisionId;
  final bool ownedByMe;
  final bool canTrash;
  final bool canEdit;
  final bool trashed;
  final List<String> parents;

  /// Vero se la voce rappresenta una cartella di Drive.
  bool get isDir => mimeType == driveFolderMime;

  /// Vero se la voce è un documento nativo di Google (Docs, Sheets, Slides...).
  bool get isGoogleDoc =>
      mimeType.startsWith(driveGoogleAppsMimePrefix) && !isDir;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'mimeType': mimeType,
        if (size != null) 'size': '$size',
        if (modifiedMs != null)
          'modifiedTime': DateTime.fromMillisecondsSinceEpoch(
            modifiedMs!,
            isUtc: true,
          ).toIso8601String(),
        if (md5 != null) 'md5Checksum': md5,
        if (version != null) 'version': '$version',
        if (headRevisionId != null) 'headRevisionId': headRevisionId,
        'ownedByMe': ownedByMe,
        'trashed': trashed,
        if (parents.isNotEmpty) 'parents': parents,
        'capabilities': {
          'canTrash': canTrash,
          'canEdit': canEdit,
        },
      };
}

/// Fornitore di access token OAuth2 per Google Drive.
typedef DriveTokenProvider = Future<String> Function({bool forceRefresh});
