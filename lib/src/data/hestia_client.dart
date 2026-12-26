/// Client HTTP puro `dart:io` per il backend Hestia (GoTrue + PostgREST).
///
/// Nessuna dipendenza pesante esterna: gestisce login/registrazione email +
/// password (principale), login con ID token Google (opzionale), rinnovo
/// sessione e persistenza per dispositivo delle routine su
/// `/rest/v1/amphion_device_routines`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Chiave di persistenza della sessione Hestia in `SharedPreferences`.
///
/// Nota: su mobile si potrà migrare questa chiave a `flutter_secure_storage`
/// per cifrare access/refresh token nel keystore di sistema.
const String hestiaSessionPrefsKey = 'amphion_hestia_session_v1';

/// Nome della tabella PostgREST che ospita i backup delle routine per device.
const String amphionDeviceRoutinesTable = 'amphion_device_routines';

/// Configurazione dell'istanza Hestia compilata via `--dart-define`.
class HestiaConfig {
  const HestiaConfig({
    required this.url,
    required this.anonKey,
  });

  /// Legge `BACKEND_URL` e `BACKEND_ANON_KEY` dai `--dart-define` di build.
  factory HestiaConfig.fromEnvironment() => const HestiaConfig(
        url: String.fromEnvironment('BACKEND_URL'),
        anonKey: String.fromEnvironment('BACKEND_ANON_KEY'),
      );

  final String url;
  final String anonKey;

  /// Vero se sia URL sia chiave anon sono presenti e non vuoti.
  bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  /// URL base normalizzato senza slash finale.
  String get normalizedUrl {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}

/// Categoria a tre stati (più rate-limit/altro) degli errori Hestia.
enum HestiaErrorKind {
  /// Rete assente, DNS fallito, connessione rifiutata o timeout.
  offline,

  /// Endpoint/tabella non ancora disponibile (`PGRST205`, `42P01`, 404).
  unavailable,

  /// Sessione scaduta o non autorizzata (HTTP 401).
  signedOut,

  /// Limite richieste superato (HTTP 429, eventuale `Retry-After`).
  rateLimited,

  /// Altro errore restituito dal server o di validazione.
  other,
}

/// Eccezione strutturata del client Hestia.
class HestiaException implements Exception {
  const HestiaException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.code,
    this.retryAfterSeconds,
  });

  final HestiaErrorKind kind;
  final String message;
  final int? statusCode;
  final String? code;
  final int? retryAfterSeconds;

  bool get isOffline => kind == HestiaErrorKind.offline;
  bool get isUnavailable => kind == HestiaErrorKind.unavailable;
  bool get isSignedOut => kind == HestiaErrorKind.signedOut;
  bool get isRateLimited => kind == HestiaErrorKind.rateLimited;

  @override
  String toString() {
    if (isRateLimited && retryAfterSeconds != null && retryAfterSeconds! > 0) {
      final minutes = (retryAfterSeconds! / 60).ceil();
      return '$message (riprova fra $minutes min)';
    }
    return message;
  }
}

/// Dati minimi dell'utente autenticato su Hestia.
class HestiaUser {
  const HestiaUser({
    required this.id,
    required this.email,
    this.providers = const [],
  });

  factory HestiaUser.fromJson(Map<String, Object?> json) {
    final providers = <String>[];
    final identities = json['identities'];
    if (identities is List) {
      for (final raw in identities) {
        if (raw is Map<String, Object?>) {
          final provider = raw['provider'];
          if (provider is String && provider.isNotEmpty) {
            providers.add(provider);
          }
        }
      }
    }
    return HestiaUser(
      id: (json['id'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      providers: providers,
    );
  }

  final String id;
  final String email;
  final List<String> providers;

  bool get hasEmailPasswordIdentity => providers.contains('email');

  Map<String, Object?> toJson() => {
        'id': id,
        'email': email,
        if (providers.isNotEmpty)
          'identities': [
            for (final provider in providers) {'provider': provider},
          ],
      };
}

/// Sessione OAuth2/GoTrue restituita da Hestia.
class HestiaSession {
  const HestiaSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.expiresAt,
  });

  factory HestiaSession.fromJson(Map<String, Object?> json) {
    final userRaw = json['user'];
    final userMap = userRaw is Map<String, Object?>
        ? userRaw
        : const <String, Object?>{};
    final expiresAtRaw = json['expires_at'];
    DateTime? expiresAt;
    if (expiresAtRaw is int) {
      expiresAt = DateTime.fromMillisecondsSinceEpoch(
        expiresAtRaw * 1000,
        isUtc: true,
      );
    } else if (expiresAtRaw is String) {
      expiresAt = DateTime.tryParse(expiresAtRaw)?.toUtc();
    } else {
      final expiresIn = json['expires_in'];
      if (expiresIn is int) {
        expiresAt = DateTime.now().toUtc().add(Duration(seconds: expiresIn));
      }
    }
    return HestiaSession(
      accessToken: (json['access_token'] as String?) ?? '',
      refreshToken: (json['refresh_token'] as String?) ?? '',
      expiresAt: expiresAt,
      user: HestiaUser.fromJson(userMap),
    );
  }

  final String accessToken;
  final String refreshToken;
  final DateTime? expiresAt;
  final HestiaUser user;

  /// Vero se il token scade entro i prossimi 60 secondi.
  bool get isExpired {
    final expiry = expiresAt;
    if (expiry == null) return false;
    return DateTime.now().toUtc().isAfter(
          expiry.subtract(const Duration(seconds: 60)),
        );
  }

  Map<String, Object?> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        if (expiresAt != null)
          'expires_at': expiresAt!.millisecondsSinceEpoch ~/ 1000,
        'user': user.toJson(),
      };
}

/// Esito di registrazione o verifica OTP: può includere o meno la sessione.
class HestiaAuthOutcome {
  const HestiaAuthOutcome({
    this.session,
    this.user,
  });

  final HestiaSession? session;
  final HestiaUser? user;

  /// Vero se il progetto richiede conferma email prima di emettere la sessione.
  bool get needsEmailConfirmation => session == null;
}

/// Record remoto delle routine di un dispositivo su `amphion_device_routines`.
class HestiaDeviceRoutineRecord {
  const HestiaDeviceRoutineRecord({
    required this.deviceId,
    required this.deviceName,
    required this.pairCount,
    required this.pairsJson,
    required this.updatedAt,
  });

  factory HestiaDeviceRoutineRecord.fromJson(Map<String, Object?> json) {
    final rawPairs = json['pairs_json'];
    final String pairsJson;
    if (rawPairs is String) {
      pairsJson = rawPairs;
    } else if (rawPairs != null) {
      pairsJson = jsonEncode(rawPairs);
    } else {
      pairsJson = '{"pairs":[]}';
    }
    final pairCountRaw = json['pair_count'];
    final pairCount = switch (pairCountRaw) {
      int value => value,
      String value => int.tryParse(value) ?? 0,
      _ => 0,
    };
    final updatedRaw = json['updated_at'];
    final updatedAt = updatedRaw is String
        ? (DateTime.tryParse(updatedRaw)?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    return HestiaDeviceRoutineRecord(
      deviceId: (json['device_id'] as String?) ?? '',
      deviceName: (json['device_name'] as String?) ?? 'Dispositivo',
      pairCount: pairCount,
      pairsJson: pairsJson,
      updatedAt: updatedAt,
    );
  }

  final String deviceId;
  final String deviceName;
  final int pairCount;
  final String pairsJson;
  final DateTime updatedAt;
}

/// Client REST verso GoTrue e PostgREST di un progetto Hestia.
class HestiaClient {
  HestiaClient({
    required this.config,
    HttpClient? httpClient,
    this.requestTimeout = const Duration(seconds: 20),
  }) : _http = httpClient ?? HttpClient() {
    _http
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 30);
  }

  final HestiaConfig config;
  final Duration requestTimeout;
  final HttpClient _http;

  /// Chiude il client HTTP sottostante.
  void close({bool force = true}) => _http.close(force: force);

  void _requireConfigured() {
    if (!config.isConfigured) {
      throw const HestiaException(
        kind: HestiaErrorKind.unavailable,
        message:
            'Backend Hestia non configurato in questa build (--dart-define=BACKEND_URL e BACKEND_ANON_KEY).',
      );
    }
  }

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(config.normalizedUrl);
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final combinedPath = base.path.isEmpty || base.path == '/'
        ? normalizedPath
        : '${base.path}$normalizedPath';
    return base.replace(
      path: combinedPath,
      queryParameters: query != null && query.isNotEmpty ? query : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Autenticazione GoTrue (`/auth/v1`)
  // ---------------------------------------------------------------------------

  /// Registrazione con email e password.
  Future<HestiaAuthOutcome> signUp({
    required String email,
    required String password,
  }) async {
    final json = await _sendJsonMap(
      'POST',
      _buildUri('/auth/v1/signup'),
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    final accessToken = json['access_token'];
    if (accessToken is String && accessToken.isNotEmpty) {
      final session = HestiaSession.fromJson(json);
      return HestiaAuthOutcome(session: session, user: session.user);
    }
    final userRaw = json['user'];
    final user = userRaw is Map<String, Object?>
        ? HestiaUser.fromJson(userRaw)
        : (json['id'] is String ? HestiaUser.fromJson(json) : null);
    return HestiaAuthOutcome(user: user);
  }

  /// Accesso principale con email e password.
  Future<HestiaSession> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final json = await _sendJsonMap(
      'POST',
      _buildUri('/auth/v1/token', const {'grant_type': 'password'}),
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    return HestiaSession.fromJson(json);
  }

  /// Accesso secondario tramite ID token Google.
  Future<HestiaSession> signInWithGoogleIdToken(String idToken) async {
    final json = await _sendJsonMap(
      'POST',
      _buildUri('/auth/v1/token', const {'grant_type': 'id_token'}),
      body: {
        'provider': 'google',
        'id_token': idToken,
      },
    );
    return HestiaSession.fromJson(json);
  }

  /// Invia la richiesta di recupero password (`POST /auth/v1/recover`).
  Future<void> recoverPassword(String email) async {
    await _send(
      'POST',
      _buildUri('/auth/v1/recover'),
      body: {'email': email.trim()},
    );
  }

  /// Verifica un codice OTP inviato via email (`POST /auth/v1/verify`).
  Future<HestiaAuthOutcome> verifyOtp({
    required String type,
    required String email,
    required String token,
  }) async {
    final json = await _sendJsonMap(
      'POST',
      _buildUri('/auth/v1/verify'),
      body: {
        'type': type,
        'email': email.trim(),
        'token': token.trim(),
      },
    );
    final accessToken = json['access_token'];
    if (accessToken is String && accessToken.isNotEmpty) {
      final session = HestiaSession.fromJson(json);
      return HestiaAuthOutcome(session: session, user: session.user);
    }
    return const HestiaAuthOutcome();
  }

  /// Imposta o cambia la password dell'utente autenticato (`PUT /auth/v1/user`).
  Future<void> updatePassword({
    required String accessToken,
    required String newPassword,
  }) async {
    await _send(
      'PUT',
      _buildUri('/auth/v1/user'),
      accessToken: accessToken,
      body: {'password': newPassword},
    );
  }

  /// Rinnova la sessione con `refresh_token`.
  Future<HestiaSession> refreshSession(String refreshToken) async {
    final json = await _sendJsonMap(
      'POST',
      _buildUri('/auth/v1/token', const {'grant_type': 'refresh_token'}),
      body: {'refresh_token': refreshToken},
    );
    return HestiaSession.fromJson(json);
  }

  /// Termina la sessione corrente (`POST /auth/v1/logout`).
  Future<void> signOut(String accessToken) async {
    await _send(
      'POST',
      _buildUri('/auth/v1/logout'),
      accessToken: accessToken,
      acceptedStatuses: const {200, 204},
    );
  }

  // ---------------------------------------------------------------------------
  // Routine per dispositivo su PostgREST (`/rest/v1/amphion_device_routines`)
  // ---------------------------------------------------------------------------

  /// Crea o aggiorna il backup delle routine del dispositivo corrente.
  Future<HestiaDeviceRoutineRecord> upsertDeviceRoutines({
    required String accessToken,
    required String userId,
    required String deviceId,
    required String deviceName,
    required String pairsJson,
    required int pairCount,
    DateTime? updatedAt,
  }) async {
    Object? decodedPairs;
    try {
      decodedPairs = jsonDecode(pairsJson);
    } on FormatException {
      decodedPairs = pairsJson;
    }

    final responseBody = await _send(
      'POST',
      _buildUri(
        '/rest/v1/$amphionDeviceRoutinesTable',
        const {'on_conflict': 'user_id,device_id'},
      ),
      accessToken: accessToken,
      headers: const {
        'Prefer': 'resolution=merge-duplicates,return=representation',
      },
      body: {
        'user_id': userId,
        'device_id': deviceId,
        'device_name': deviceName,
        'pair_count': pairCount,
        'pairs_json': decodedPairs,
        'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
      },
      isRest: true,
    );

    if (responseBody.isNotEmpty) {
      final decoded = jsonDecode(responseBody);
      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;
        if (first is Map<String, Object?>) {
          return HestiaDeviceRoutineRecord.fromJson(first);
        }
      } else if (decoded is Map<String, Object?>) {
        return HestiaDeviceRoutineRecord.fromJson(decoded);
      }
    }

    return HestiaDeviceRoutineRecord(
      deviceId: deviceId,
      deviceName: deviceName,
      pairCount: pairCount,
      pairsJson: pairsJson,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  /// Elenca tutti i dispositivi salvati per l'utente autenticato.
  Future<List<HestiaDeviceRoutineRecord>> listDeviceRoutines({
    required String accessToken,
  }) async {
    final responseBody = await _send(
      'GET',
      _buildUri(
        '/rest/v1/$amphionDeviceRoutinesTable',
        const {
          'select': 'device_id,device_name,pair_count,pairs_json,updated_at',
          'order': 'updated_at.desc',
        },
      ),
      accessToken: accessToken,
      isRest: true,
    );
    if (responseBody.trim().isEmpty) return const [];
    final decoded = jsonDecode(responseBody);
    if (decoded is! List) {
      throw const HestiaException(
        kind: HestiaErrorKind.other,
        message: 'Risposta elenco routine non valida da Hestia.',
      );
    }
    return [
      for (final item in decoded)
        if (item is Map<String, Object?>)
          HestiaDeviceRoutineRecord.fromJson(item),
    ];
  }

  /// Elimina il backup remoto associato a [deviceId].
  Future<void> deleteDeviceRoutines({
    required String accessToken,
    required String deviceId,
  }) async {
    await _send(
      'DELETE',
      _buildUri(
        '/rest/v1/$amphionDeviceRoutinesTable',
        {'device_id': 'eq.$deviceId'},
      ),
      accessToken: accessToken,
      acceptedStatuses: const {200, 204},
      isRest: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Trasporto HTTP interno
  // ---------------------------------------------------------------------------

  Future<Map<String, Object?>> _sendJsonMap(
    String method,
    Uri uri, {
    String? accessToken,
    Map<String, String> headers = const {},
    Object? body,
    bool isRest = false,
  }) async {
    final raw = await _send(
      method,
      uri,
      accessToken: accessToken,
      headers: headers,
      body: body,
      isRest: isRest,
    );
    if (raw.trim().isEmpty) return const {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const HestiaException(
        kind: HestiaErrorKind.other,
        message: 'Risposta JSON non valida da Hestia.',
      );
    }
    return decoded;
  }

  Future<String> _send(
    String method,
    Uri uri, {
    String? accessToken,
    Map<String, String> headers = const {},
    Object? body,
    Set<int> acceptedStatuses = const {200, 201, 204},
    bool isRest = false,
  }) async {
    _requireConfigured();

    HttpClientRequest? request;
    HttpClientResponse response;
    try {
      request = await _http.openUrl(method, uri).timeout(requestTimeout);
      request.headers.set('apikey', config.anonKey.trim());
      if (accessToken != null && accessToken.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $accessToken',
        );
      }
      headers.forEach(request.headers.set);

      if (body != null) {
        final payload = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.contentLength = payload.length;
        request.add(payload);
      } else if (method != 'GET' && method != 'HEAD') {
        request.contentLength = 0;
      }

      response = await request.close().timeout(requestTimeout);
    } on TimeoutException {
      request?.abort();
      throw const HestiaException(
        kind: HestiaErrorKind.offline,
        message: 'Timeout di connessione verso Hestia.',
      );
    } on SocketException catch (error) {
      request?.abort();
      throw HestiaException(
        kind: HestiaErrorKind.offline,
        message: 'Hestia non raggiungibile (offline): ${error.message}',
      );
    } on HandshakeException catch (error) {
      request?.abort();
      throw HestiaException(
        kind: HestiaErrorKind.offline,
        message: 'Errore TLS verso Hestia: ${error.message}',
      );
    } on HttpException catch (error) {
      request?.abort();
      throw HestiaException(
        kind: HestiaErrorKind.offline,
        message: 'Errore di rete verso Hestia: ${error.message}',
      );
    }

    final responseBody = await utf8.decodeStream(response);
    final status = response.statusCode;
    if (acceptedStatuses.contains(status)) {
      return responseBody;
    }

    final retryAfter = int.tryParse(
      (response.headers.value(HttpHeaders.retryAfterHeader) ?? '').trim(),
    );
    throw _parseError(
      status: status,
      body: responseBody,
      isRest: isRest,
      retryAfterSeconds: retryAfter,
    );
  }

  HestiaException _parseError({
    required int status,
    required String body,
    required bool isRest,
    int? retryAfterSeconds,
  }) {
    String? code;
    String? message;

    if (body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, Object?>) {
          code = (decoded['code'] as String?) ??
              (decoded['error_code'] as String?) ??
              (decoded['error'] as String?);
          message = (decoded['message'] as String?) ??
              (decoded['msg'] as String?) ??
              (decoded['error_description'] as String?);
        }
      } on FormatException {
        // Mantiene messaggio predefinito.
      }
    }

    if (status == HttpStatus.unauthorized) {
      return HestiaException(
        kind: HestiaErrorKind.signedOut,
        statusCode: status,
        code: code,
        message: message ?? 'Sessione scaduta: effettua nuovamente l\'accesso.',
      );
    }

    if (status == HttpStatus.tooManyRequests) {
      return HestiaException(
        kind: HestiaErrorKind.rateLimited,
        statusCode: status,
        code: code,
        retryAfterSeconds: retryAfterSeconds,
        message: message ?? 'Troppi tentativi: riprova più tardi.',
      );
    }

    if (code == 'PGRST205' ||
        code == '42P01' ||
        (isRest && status == HttpStatus.notFound)) {
      return HestiaException(
        kind: HestiaErrorKind.unavailable,
        statusCode: status,
        code: code,
        message: message ??
            'Tabella delle routine non disponibile su Hestia ($code).',
      );
    }

    if (code == '42501') {
      return HestiaException(
        kind: HestiaErrorKind.other,
        statusCode: status,
        code: code,
        message: message ??
            'Accesso negato alle routine su Hestia (permesso RLS rifiutato, $code).',
      );
    }

    return HestiaException(
      kind: HestiaErrorKind.other,
      statusCode: status,
      code: code,
      message: message ?? 'Errore Hestia (HTTP $status).',
    );
  }
}
