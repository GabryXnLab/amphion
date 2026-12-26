/// Gestione dell'autenticazione OAuth2 per Google Drive via `google_sign_in` v7.
///
/// Usa direttamente [GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes]
/// perché Play Services non espone un refresh token persistibile: l'access token
/// viene tenuto solo in memoria per ~45 minuti, mai salvato come finto refresh
/// token su disco.
library;

import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'drive_models.dart';

/// Voce della cache in memoria per un access token.
typedef _CachedToken = ({String token, DateTime obtainedAt});

/// Autenticatore per uno o più account Google Drive.
class DriveAuth {
  DriveAuth({
    GoogleSignInPlatform? platform,
    DateTime Function()? clock,
    this._tokenLifetime = const Duration(minutes: 45),
    this._serverClientId,
  })  : _platform = platform ?? GoogleSignInPlatform.instance,
        _clock = clock ?? DateTime.now;

  final GoogleSignInPlatform _platform;
  final DateTime Function() _clock;
  final Duration _tokenLifetime;
  final String? _serverClientId;

  final Map<String, _CachedToken> _tokens = {};
  bool _initialized = false;

  String _cacheKey(String email, String scope) =>
      '${email.trim().toLowerCase()}|$scope';

  /// Garantisce che `GoogleSignIn.instance` sia inizializzato una sola volta
  /// con il `serverClientId` configurato.
  Future<void> ensureInitialized() => _ensureInitialized();

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: _serverClientId);
    _initialized = true;
  }

  /// Avvia l'accesso interattivo mostrando la finestra di Google.
  ///
  /// Va chiamata solo in risposta a un'azione esplicita dell'utente.
  Future<GoogleSignInAccount> signInInteractive({
    List<String> scopes = const [driveWriteScope],
  }) async {
    await _ensureInitialized();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate(scopeHint: scopes);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const DriveAuthRequiredException(
          'Accesso Google annullato dall\'utente',
        );
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw const DriveException(
          'Google Sign-In non configurato in questa build '
          '(manca google-services.json o GOOGLE_SERVER_CLIENT_ID).',
          reason: 'clientConfigurationError',
        );
      }
      throw DriveException(
        'Accesso Google non riuscito: ${error.description ?? error.code.name}',
        reason: error.code.name,
      );
    }

    if (scopes.isNotEmpty) {
      final scope = scopes.first;
      await tokenForAccount(
        account.email,
        forceRefresh: true,
        promptIfUnauthorized: true,
        scope: scope,
      );
    }
    return account;
  }

  /// Restituisce un access token valido per [email] e [scope].
  ///
  /// In background (`promptIfUnauthorized: false`), se manca l'autorizzazione
  /// solleva [DriveAuthRequiredException] così il chiamante può marcare
  /// `needsReauth = true` sull'account.
  Future<String> tokenForAccount(
    String email, {
    bool forceRefresh = false,
    bool promptIfUnauthorized = false,
    String scope = driveWriteScope,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final key = _cacheKey(normalizedEmail, scope);
    final cached = _tokens[key];

    if (!forceRefresh &&
        cached != null &&
        _clock().difference(cached.obtainedAt) < _tokenLifetime) {
      return cached.token;
    }

    if (forceRefresh && cached != null) {
      await _safeClearPlatformToken(cached.token);
      _tokens.remove(key);
    }

    final ClientAuthorizationTokenData? granted;
    try {
      granted = await _platform.clientAuthorizationTokensForScopes(
        ClientAuthorizationTokensForScopesParameters(
          request: AuthorizationRequestDetails(
            scopes: [scope],
            userId: null,
            email: normalizedEmail.isEmpty ? null : normalizedEmail,
            promptIfUnauthorized: promptIfUnauthorized,
          ),
        ),
      );
    } on GoogleSignInException catch (error) {
      if (!promptIfUnauthorized ||
          error.code == GoogleSignInExceptionCode.canceled) {
        throw DriveAuthRequiredException(
          'Permesso Google Drive richiesto per $normalizedEmail',
        );
      }
      throw DriveException(
        'Autorizzazione Google Drive negata: '
        '${error.description ?? error.code.name}',
        reason: error.code.name,
      );
    }

    final accessToken = granted?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw DriveAuthRequiredException(
        'Autorizzazione Google Drive mancante per $normalizedEmail',
      );
    }

    _tokens[key] = (token: accessToken, obtainedAt: _clock());
    return accessToken;
  }

  /// Crea un [DriveTokenProvider] in background per [email].
  DriveTokenProvider tokenProviderFor(
    String email, {
    String scope = driveWriteScope,
  }) =>
      ({bool forceRefresh = false}) => tokenForAccount(
            email,
            forceRefresh: forceRefresh,
            promptIfUnauthorized: false,
            scope: scope,
          );

  /// Rimuove il token memorizzato in cache per [email] (e opzionalmente [scope]).
  Future<void> clearCachedToken(String email, {String? scope}) async {
    final normalizedEmail = email.trim().toLowerCase();
    final prefix = '$normalizedEmail|';
    final keysToRemove = _tokens.keys.where((key) {
      if (scope != null) return key == _cacheKey(normalizedEmail, scope);
      return key.startsWith(prefix);
    }).toList(growable: false);

    for (final key in keysToRemove) {
      final entry = _tokens.remove(key);
      if (entry != null) {
        await _safeClearPlatformToken(entry.token);
      }
    }
  }

  /// Disconnette [email] rimuovendo i token in memoria e chiudendo la sessione.
  Future<void> signOut(String email) async {
    await clearCachedToken(email);
    try {
      await _platform.signOut(const SignOutParams());
    } on GoogleSignInException {
      // Ignora errori di sign-out: i token locali sono già stati rimossi.
    }
  }

  Future<void> _safeClearPlatformToken(String token) async {
    try {
      await _platform.clearAuthorizationToken(
        ClearAuthorizationTokenParams(accessToken: token),
      );
    } on GoogleSignInException {
      // Se il token è già invalido lato Play Services non blocchiamo il rinnovo.
    }
  }
}
