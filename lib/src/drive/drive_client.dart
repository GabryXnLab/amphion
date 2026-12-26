/// Client REST puro `dart:io` per Google Drive API v3.
///
/// Nessuna dipendenza da `googleapis`: copre solo elenco, metadati, creazione
/// cartelle, caricamento (multipart e resumable con 308), download a flusso
/// con `Range`, cestino, rinomina/spostamento e `startPageToken`.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../core/filters.dart';
import '../core/models.dart';
import '../core/path_utils.dart';
import '../core/result.dart';
import 'drive_models.dart';

/// Client REST verso le API v3 di Google Drive.
class DriveClient {
  DriveClient({
    required DriveTokenProvider tokenProvider,
    this.baseUrl = 'https://www.googleapis.com',
    this.uploadBaseUrl = 'https://www.googleapis.com',
    this.requestTimeout = const Duration(seconds: 30),
    this.stallTimeout = const Duration(seconds: 30),
    this.maxRetries = 5,
    this.maxSessionRecreations = 2,
    this.multipartThreshold = defaultMultipartThreshold,
    int resumableChunkSize = defaultResumableChunkSize,
    Random? random,
    HttpClient? httpClient,
  })  : assert(
          resumableChunkSize > 0 &&
              resumableChunkSize % chunkGranularityBytes == 0,
          'resumableChunkSize deve essere un multiplo positivo di 256 KiB',
        ),
        _tokenProvider = tokenProvider,
        _resumableChunkSize = resumableChunkSize,
        _random = random ?? Random(),
        _http = httpClient ?? HttpClient() {
    _http
      ..connectionTimeout = const Duration(seconds: 15)
      ..maxConnectionsPerHost = 6
      ..idleTimeout = const Duration(seconds: 30);
  }

  /// Soglia oltre la quale un file usa il caricamento resumable (5 MiB).
  static const int defaultMultipartThreshold = 5 * 1024 * 1024;

  /// Granularità obbligatoria dei chunk resumable di Google Drive (256 KiB).
  static const int chunkGranularityBytes = 256 * 1024;

  /// Dimensione predefinita del chunk resumable (1 MiB, multiplo di 256 KiB).
  static const int defaultResumableChunkSize = 1024 * 1024;

  final DriveTokenProvider _tokenProvider;
  final String baseUrl;
  final String uploadBaseUrl;
  final Duration requestTimeout;
  final Duration stallTimeout;
  final int maxRetries;
  final int maxSessionRecreations;
  final int multipartThreshold;
  final int _resumableChunkSize;
  final Random _random;
  final HttpClient _http;

  /// Finestra globale di attesa richiesta da Drive con `Retry-After` / backoff.
  DateTime _calmUntil = DateTime.fromMillisecondsSinceEpoch(0);

  /// Chiude il client HTTP sottostante.
  void close({bool force = true}) => _http.close(force: force);

  /// Costruisce un [Uri] partendo da [origin] preservando eventuali prefissi.
  Uri _buildUri(String origin, String path, [Map<String, String>? query]) {
    final base = Uri.parse(origin);
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final combinedPath = base.path.endsWith('/') && base.path.length > 1
        ? '${base.path.substring(0, base.path.length - 1)}$normalizedPath'
        : base.path == '/'
            ? normalizedPath
            : '${base.path}$normalizedPath';
    return base.replace(
      path: combinedPath,
      queryParameters: query != null && query.isNotEmpty ? query : null,
    );
  }

  /// Esegue l'escape dei caratteri speciali nelle query Drive.
  static String escapeQueryValue(String value) =>
      value.replaceAll(r'\', r'\\').replaceAll("'", r"\'");

  /// Analizza l'header `Range: bytes=0-N` restituito da Drive con HTTP 308.
  ///
  /// Ritorna il numero di byte già ricevuti dal server (`N + 1`), oppure `0`
  /// se l'header è assente o non valido.
  static int parseCommittedBytes(String? rangeHeader) {
    if (rangeHeader == null || rangeHeader.isEmpty) return 0;
    final match = RegExp(r'bytes=\d+-(\d+)').firstMatch(rangeHeader);
    if (match == null) return 0;
    final end = int.tryParse(match.group(1)!);
    if (end == null || end < 0) return 0;
    return end + 1;
  }

  /// Elenca tutti i figli non cestinati di [folderId] gestendo la paginazione.
  Future<List<DriveFolderEntry>> listChildren(String folderId) async {
    final entries = <DriveFolderEntry>[];
    String? pageToken;
    final escaped = escapeQueryValue(folderId);
    final query = "'$escaped' in parents and trashed = false";

    do {
      final params = <String, String>{
        'q': query,
        'fields': 'nextPageToken,files($driveItemFields)',
        'pageSize': '1000',
        'supportsAllDrives': 'true',
        'includeItemsFromAllDrives': 'true',
        if (pageToken != null) 'pageToken': pageToken,
      };
      final response = await _send(
        'GET',
        _buildUri(baseUrl, '/drive/v3/files', params),
      );
      final body = await _readBody(response);
      final json = _decodeJsonMap(body);
      final files = json['files'];
      if (files is List) {
        for (final raw in files) {
          if (raw is Map<String, Object?> && raw['id'] is String) {
            entries.add(DriveFolderEntry.fromJson(raw));
          }
        }
      }
      final next = json['nextPageToken'];
      pageToken = next is String && next.isNotEmpty ? next : null;
    } while (pageToken != null);

    return entries;
  }

  /// Scansione ricorsiva in ampiezza (BFS) a partire da [rootFolderId].
  ///
  /// Normalizza i nomi in Unicode NFC e segnala esplicitamente sia i duplicati
  /// esatti nella stessa cartella sia le collisioni case-insensitive senza
  /// mai sovrascrivere silenziosamente una voce.
  Future<RemoteScanResult> listRecursiveBfs(
    String rootFolderId, {
    SyncFilter? filter,
  }) async {
    final pathFilter = filter != null ? PathFilter(filter) : null;
    final DriveFolderEntry? root;
    try {
      root = await getMetadata(rootFolderId);
    } on DriveException catch (error) {
      return RemoteScanResult(
        rootState: error.isNotFound ? ReadState.absent : ReadState.unknown,
        error: error.message,
      );
    } on Object catch (error) {
      return RemoteScanResult(
        rootState: ReadState.unknown,
        error: error.toString(),
      );
    }

    if (root == null || root.trashed) {
      return const RemoteScanResult(rootState: ReadState.absent);
    }
    if (!root.isDir) {
      return RemoteScanResult(
        rootState: ReadState.unknown,
        error: 'L\'ID radice $rootFolderId non è una cartella',
      );
    }

    final entries = <RemoteEntry>[];
    final collisions = <String>[];
    final warnings = <String>[];
    final visitedFolders = <String>{rootFolderId};
    final queue = Queue<({String id, String relPath})>()
      ..add((id: rootFolderId, relPath: ''));

    try {
      while (queue.isNotEmpty) {
        final current = queue.removeFirst();
        final children = await listChildren(current.id);

        final seenExact = <String, DriveFolderEntry>{};
        final seenLower = <String, List<DriveFolderEntry>>{};

        for (final child in children) {
          final normalizedName = normalizeNfc(child.name);
          final relPath = current.relPath.isEmpty
              ? normalizedName
              : '${current.relPath}/$normalizedName';

          if (pathFilter != null &&
              pathFilter.isExcluded(
                relPath,
                isDir: child.isDir,
                sizeBytes: child.isDir ? null : child.size,
                mimeType: child.mimeType,
              )) {
            continue;
          }

          if (child.isGoogleDoc) {
            warnings.add(
              'Documento Google ignorato (non scaricabile come file binario): '
              '$relPath',
            );
          }

          // Rilevazione duplicati esatti (dopo normalizzazione NFC).
          final previousExact = seenExact[normalizedName];
          if (previousExact != null) {
            collisions.add(relPath);
            warnings.add(
              'Nome duplicato su Drive in "$relPath" '
              '(id: ${previousExact.id}, ${child.id})',
            );
            continue;
          }
          seenExact[normalizedName] = child;

          // Rilevazione collisioni case-insensitive nella stessa cartella.
          final lowerKey = foldKey(normalizedName);
          final lowerBucket = seenLower.putIfAbsent(lowerKey, () => []);
          if (lowerBucket.isNotEmpty) {
            collisions.add(relPath);
            warnings.add(
              'Collisione case-insensitive su Drive in "$relPath" '
              'con "${lowerBucket.first.name}"',
            );
          }
          lowerBucket.add(child);

          entries.add(_toRemoteEntry(child, relPath));

          if (child.isDir && visitedFolders.add(child.id)) {
            queue.add((id: child.id, relPath: relPath));
          }
        }
      }
    } on DriveException catch (error) {
      return RemoteScanResult(
        rootState: ReadState.unknown,
        error: error.message,
        entries: entries,
        collisions: collisions,
        warnings: warnings,
      );
    } on Object catch (error) {
      return RemoteScanResult(
        rootState: ReadState.unknown,
        error: error.toString(),
        entries: entries,
        collisions: collisions,
        warnings: warnings,
      );
    }

    return RemoteScanResult(
      rootState: ReadState.present,
      entries: entries,
      collisions: collisions,
      warnings: warnings,
    );
  }

  /// Legge i metadati di [fileId]; restituisce `null` se non trovato (404).
  Future<DriveFolderEntry?> getMetadata(String fileId) async {
    try {
      final response = await _send(
        'GET',
        _buildUri(
          baseUrl,
          '/drive/v3/files/${Uri.encodeComponent(fileId)}',
          const {
            'fields': driveItemFields,
            'supportsAllDrives': 'true',
          },
        ),
      );
      final json = _decodeJsonMap(await _readBody(response));
      return DriveFolderEntry.fromJson(json);
    } on DriveException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  /// Crea una nuova cartella [name] dentro [parentId].
  Future<DriveFolderEntry> createFolder(String name, String parentId) async {
    final payload = utf8.encode(jsonEncode({
      'name': name,
      'mimeType': driveFolderMime,
      'parents': [parentId],
    }));
    final response = await _send(
      'POST',
      _buildUri(baseUrl, '/drive/v3/files', const {
        'fields': driveItemFields,
        'supportsAllDrives': 'true',
      }),
      write: (request) async {
        request.headers.contentType = ContentType.json;
        request.contentLength = payload.length;
        request.add(payload);
      },
    );
    return DriveFolderEntry.fromJson(_decodeJsonMap(await _readBody(response)));
  }

  /// Carica un file piccolo (≤ 5 MiB) in una singola richiesta multipart.
  Future<DriveFolderEntry> uploadMultipart({
    required String name,
    required String parentId,
    required List<int> bytes,
    String? existingFileId,
    String? mimeType,
    DateTime? modifiedTime,
  }) async {
    final isUpdate = existingFileId != null && existingFileId.isNotEmpty;
    final metadata = <String, Object?>{
      'name': name,
      if (!isUpdate) 'parents': [parentId],
      if (modifiedTime != null)
        'modifiedTime': modifiedTime.toUtc().toIso8601String(),
    };
    final boundary =
        'amphion-${_random.nextInt(1 << 31)}-${DateTime.now().microsecondsSinceEpoch}';
    final contentType = mimeType ?? 'application/octet-stream';
    final head = utf8.encode(
      '--$boundary\r\n'
      'Content-Type: application/json; charset=UTF-8\r\n\r\n'
      '${jsonEncode(metadata)}\r\n'
      '--$boundary\r\n'
      'Content-Type: $contentType\r\n\r\n',
    );
    final tail = utf8.encode('\r\n--$boundary--\r\n');
    final path = isUpdate
        ? '/upload/drive/v3/files/${Uri.encodeComponent(existingFileId)}'
        : '/upload/drive/v3/files';

    final response = await _send(
      isUpdate ? 'PATCH' : 'POST',
      _buildUri(uploadBaseUrl, path, const {
        'uploadType': 'multipart',
        'supportsAllDrives': 'true',
        'fields': driveItemFields,
      }),
      write: (request) async {
        request.headers.set(
          HttpHeaders.contentTypeHeader,
          'multipart/related; boundary=$boundary',
        );
        request.contentLength = head.length + bytes.length + tail.length;
        request
          ..add(head)
          ..add(bytes)
          ..add(tail);
      },
    );
    return DriveFolderEntry.fromJson(_decodeJsonMap(await _readBody(response)));
  }

  /// Carica un file con protocollo resumable a chunk (multipli di 256 KiB).
  ///
  /// Gestisce `308 Resume Incomplete` con parsing di `Range: bytes=0-N`,
  /// ri-creazione della sessione su `404`/`410`, cancellazione cooperativa e
  /// retry con backoff esponenziale + jitter sui singoli chunk.
  Future<DriveFolderEntry> uploadResumable({
    required String name,
    required String parentId,
    required int totalSize,
    required Stream<List<int>> Function(int offset) openFromOffset,
    String? existingFileId,
    String? mimeType,
    DateTime? modifiedTime,
    void Function(int sent, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final effectiveMime = mimeType ?? 'application/octet-stream';
    var sessionRecreations = 0;

    while (true) {
      _throwIfCancelled(isCancelled);
      final sessionUri = await _startResumableSession(
        name: name,
        parentId: parentId,
        totalSize: totalSize,
        existingFileId: existingFileId,
        mimeType: effectiveMime,
        modifiedTime: modifiedTime,
      );

      try {
        return await _uploadResumableChunks(
          sessionUri: sessionUri,
          totalSize: totalSize,
          openFromOffset: openFromOffset,
          mimeType: effectiveMime,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
      } on DriveException catch (error) {
        if ((error.isNotFound || error.isGone) &&
            sessionRecreations < maxSessionRecreations) {
          sessionRecreations++;
          continue;
        }
        rethrow;
      }
    }
  }

  Future<Uri> _startResumableSession({
    required String name,
    required String parentId,
    required int totalSize,
    required String mimeType,
    String? existingFileId,
    DateTime? modifiedTime,
  }) async {
    final isUpdate = existingFileId != null && existingFileId.isNotEmpty;
    final metadata = utf8.encode(jsonEncode({
      'name': name,
      if (!isUpdate) 'parents': [parentId],
      if (modifiedTime != null)
        'modifiedTime': modifiedTime.toUtc().toIso8601String(),
    }));
    final path = isUpdate
        ? '/upload/drive/v3/files/${Uri.encodeComponent(existingFileId)}'
        : '/upload/drive/v3/files';

    final response = await _send(
      isUpdate ? 'PATCH' : 'POST',
      _buildUri(uploadBaseUrl, path, const {
        'uploadType': 'resumable',
        'supportsAllDrives': 'true',
        'fields': driveItemFields,
      }),
      headers: {
        'X-Upload-Content-Type': mimeType,
        'X-Upload-Content-Length': '$totalSize',
      },
      write: (request) async {
        request.headers.contentType = ContentType.json;
        request.contentLength = metadata.length;
        request.add(metadata);
      },
    );
    await _drainResponse(response);

    final location = response.headers.value(HttpHeaders.locationHeader);
    if (location == null || location.isEmpty) {
      throw const DriveException(
        'Google Drive non ha restituito la URI della sessione resumable',
      );
    }
    final parsed = Uri.parse(location);
    if (parsed.queryParameters.containsKey('fields')) return parsed;
    return parsed.replace(
      queryParameters: {
        ...parsed.queryParameters,
        'fields': driveItemFields,
      },
    );
  }

  Future<DriveFolderEntry> _uploadResumableChunks({
    required Uri sessionUri,
    required int totalSize,
    required Stream<List<int>> Function(int offset) openFromOffset,
    required String mimeType,
    void Function(int sent, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (totalSize == 0) {
      _throwIfCancelled(isCancelled);
      final response = await _send(
        'PUT',
        sessionUri,
        acceptedStatuses: const {200, 201},
        headers: {
          HttpHeaders.contentTypeHeader: mimeType,
          HttpHeaders.contentRangeHeader: 'bytes */0',
        },
      );
      final entry =
          DriveFolderEntry.fromJson(_decodeJsonMap(await _readBody(response)));
      onProgress?.call(0, 0);
      return entry;
    }

    var offset = 0;
    while (offset < totalSize) {
      _throwIfCancelled(isCancelled);
      final remaining = totalSize - offset;
      final targetLength = remaining < _resumableChunkSize
          ? remaining
          : _resumableChunkSize;
      final chunk = await _readChunk(openFromOffset, offset, targetLength);
      if (chunk.isEmpty) {
        throw DriveException(
          'Flusso terminato prematuramente all\'offset $offset su $totalSize',
        );
      }
      final end = offset + chunk.length - 1;

      final response = await _send(
        'PUT',
        sessionUri,
        acceptedStatuses: const {200, 201, 308},
        headers: {
          HttpHeaders.contentTypeHeader: mimeType,
          HttpHeaders.contentRangeHeader: 'bytes $offset-$end/$totalSize',
        },
        write: (request) async {
          request.contentLength = chunk.length;
          request.add(chunk);
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final entry = DriveFolderEntry.fromJson(
          _decodeJsonMap(await _readBody(response)),
        );
        onProgress?.call(totalSize, totalSize);
        return entry;
      }

      // HTTP 308 Resume Incomplete: avanza fino all'ultimo byte confermato.
      await _drainResponse(response);
      final rangeHeader = response.headers.value(HttpHeaders.rangeHeader);
      final committed = parseCommittedBytes(rangeHeader);
      offset = committed > offset ? committed : offset + chunk.length;
      onProgress?.call(offset, totalSize);
    }

    // Se il ciclo termina dopo un 308 sull'ultimo byte, interroghiamo lo stato.
    final probe = await _send(
      'PUT',
      sessionUri,
      acceptedStatuses: const {200, 201},
      headers: {
        HttpHeaders.contentRangeHeader: 'bytes */$totalSize',
      },
    );
    return DriveFolderEntry.fromJson(_decodeJsonMap(await _readBody(probe)));
  }

  /// Legge al massimo [maxBytes] byte aprendo lo stream da [offset].
  Future<Uint8List> _readChunk(
    Stream<List<int>> Function(int offset) openFromOffset,
    int offset,
    int maxBytes,
  ) async {
    final builder = BytesBuilder(copy: false);
    final iterator = StreamIterator<List<int>>(openFromOffset(offset));
    try {
      while (builder.length < maxBytes && await iterator.moveNext()) {
        final data = iterator.current;
        final needed = maxBytes - builder.length;
        if (data.length <= needed) {
          builder.add(data);
        } else {
          builder.add(data.sublist(0, needed));
          break;
        }
      }
    } finally {
      await iterator.cancel();
    }
    return builder.takeBytes();
  }

  /// Apre il flusso di download di [fileId], opzionalmente riprendendo da [offset].
  Future<Stream<List<int>>> downloadToStream(
    String fileId, {
    int offset = 0,
  }) async {
    final headers = <String, String>{
      if (offset > 0) HttpHeaders.rangeHeader: 'bytes=$offset-',
    };
    final response = await _send(
      'GET',
      _buildUri(
        baseUrl,
        '/drive/v3/files/${Uri.encodeComponent(fileId)}',
        const {
          'alt': 'media',
          'supportsAllDrives': 'true',
        },
      ),
      acceptedStatuses: const {200, 206},
      headers: headers,
    );
    return _watchStream(response);
  }

  /// Sposta [fileId] nel cestino (`trashed = true`). Mai eliminazione definitiva.
  Future<void> trashFile(String fileId) async {
    final payload = utf8.encode(jsonEncode(const {'trashed': true}));
    final response = await _send(
      'PATCH',
      _buildUri(
        baseUrl,
        '/drive/v3/files/${Uri.encodeComponent(fileId)}',
        const {
          'fields': 'id,trashed',
          'supportsAllDrives': 'true',
        },
      ),
      write: (request) async {
        request.headers.contentType = ContentType.json;
        request.contentLength = payload.length;
        request.add(payload);
      },
    );
    await _drainResponse(response);
  }

  /// Rinomina e/o sposta [fileId] tra cartelle.
  Future<DriveFolderEntry> moveOrRename(
    String fileId, {
    String? newName,
    String? addParentId,
    String? removeParentId,
  }) async {
    final params = <String, String>{
      'fields': driveItemFields,
      'supportsAllDrives': 'true',
      if (addParentId != null && addParentId.isNotEmpty)
        'addParents': addParentId,
      if (removeParentId != null && removeParentId.isNotEmpty)
        'removeParents': removeParentId,
    };
    final body = <String, Object?>{
      if (newName != null) 'name': newName,
    };
    final payload = utf8.encode(jsonEncode(body));
    final response = await _send(
      'PATCH',
      _buildUri(
        baseUrl,
        '/drive/v3/files/${Uri.encodeComponent(fileId)}',
        params,
      ),
      write: (request) async {
        request.headers.contentType = ContentType.json;
        request.contentLength = payload.length;
        request.add(payload);
      },
    );
    return DriveFolderEntry.fromJson(_decodeJsonMap(await _readBody(response)));
  }

  /// Ottiene il token iniziale per il futuro sync incrementale via `changes.list`.
  Future<String> getStartPageToken() async {
    final response = await _send(
      'GET',
      _buildUri(
        baseUrl,
        '/drive/v3/changes/startPageToken',
        const {'supportsAllDrives': 'true'},
      ),
    );
    final json = _decodeJsonMap(await _readBody(response));
    final token = json['startPageToken'];
    if (token is! String || token.isEmpty) {
      throw const DriveException(
        'Risposta startPageToken non valida da Google Drive',
      );
    }
    return token;
  }

  /// Esegue una richiesta HTTP con refresh token 401 singolo e retry con
  /// backoff esponenziale + jitter su errori transitori.
  Future<HttpClientResponse> _send(
    String method,
    Uri uri, {
    Set<int> acceptedStatuses = const {200, 201, 204},
    Map<String, String> headers = const {},
    Future<void> Function(HttpClientRequest request)? write,
  }) async {
    var refreshedAuth = false;
    var forceRefreshNext = false;

    for (var attempt = 0;; attempt++) {
      final waitCalm = _calmUntil.difference(DateTime.now());
      if (waitCalm > Duration.zero) {
        await Future<void>.delayed(waitCalm);
      }

      final token = await _tokenProvider(forceRefresh: forceRefreshNext);
      forceRefreshNext = false;

      HttpClientRequest? request;
      HttpClientResponse response;
      try {
        final opening = _http.openUrl(method, uri);
        request = await opening.timeout(
          requestTimeout,
          onTimeout: () {
            unawaited(opening.then(_abandon, onError: (Object _) {}));
            throw TimeoutException(
              'Timeout apertura connessione verso Drive',
              requestTimeout,
            );
          },
        );
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        headers.forEach(request.headers.set);

        if (write != null) {
          final writeFuture = write(request);
          await writeFuture.timeout(_transferTimeout(request.contentLength));
        } else if (method != 'GET' && method != 'HEAD') {
          request.contentLength = 0;
        }

        response = await request.close().timeout(
              _transferTimeout(request.contentLength),
            );
      } on Object catch (error) {
        if (request != null) _abandon(request);
        if (_isTransientNetworkError(error) && attempt < maxRetries) {
          await Future<void>.delayed(_backoffDelay(attempt));
          continue;
        }
        if (error is TimeoutException) {
          throw DriveException(
            'Timeout richiesta verso Google Drive: ${error.message ?? ''}'.trim(),
            isTimeout: true,
          );
        }
        if (error is SocketException ||
            error is HandshakeException ||
            error is HttpException) {
          throw DriveException('Errore di rete verso Google Drive: $error');
        }
        rethrow;
      }

      final status = response.statusCode;
      if (acceptedStatuses.contains(status)) {
        return response;
      }

      final errorBody = await _readBody(response).catchError((_) => '');
      final parsedError = _parseDriveError(errorBody, status);

      // 401: delega al tokenProvider(forceRefresh: true) una sola volta.
      if (status == HttpStatus.unauthorized && !refreshedAuth) {
        refreshedAuth = true;
        forceRefreshNext = true;
        continue;
      }

      if (status == HttpStatus.unauthorized) {
        throw DriveAuthRequiredException(parsedError.message);
      }

      if (status == HttpStatus.forbidden &&
          parsedError.reason == 'insufficientPermissions') {
        throw DriveAuthRequiredException(
          parsedError.message,
          'insufficientPermissions',
        );
      }

      // Retry con backoff esponenziale + jitter solo su errori ritentabili
      // (mai 401, 404, 410 o storageQuotaExceeded).
      if (parsedError.isRetryable && attempt < maxRetries) {
        final retryAfter = _parseRetryAfter(
          response.headers.value(HttpHeaders.retryAfterHeader),
        );
        final backoff = _backoffDelay(attempt);
        final delay =
            retryAfter != null && retryAfter > backoff ? retryAfter : backoff;
        final until = DateTime.now().add(delay);
        if (until.isAfter(_calmUntil)) _calmUntil = until;
        await Future<void>.delayed(delay);
        continue;
      }

      throw parsedError;
    }
  }

  bool _isTransientNetworkError(Object error) =>
      error is SocketException ||
      error is HandshakeException ||
      error is HttpException ||
      error is TimeoutException;

  Duration _transferTimeout(int contentLength) {
    if (contentLength <= 0) return requestTimeout;
    // Aggiunge margine proporzionale alla dimensione (almeno ~32 KB/s).
    return requestTimeout + Duration(milliseconds: contentLength ~/ 32);
  }

  Duration _backoffDelay(int attempt) {
    final baseMs = min(30000, 500 << attempt);
    final jitterFactor = 0.75 + _random.nextDouble() * 0.5;
    return Duration(milliseconds: max(50, (baseMs * jitterFactor).round()));
  }

  Duration? _parseRetryAfter(String? header) {
    if (header == null || header.trim().isEmpty) return null;
    final seconds = int.tryParse(header.trim());
    if (seconds == null) return null;
    return Duration(seconds: seconds.clamp(0, 120));
  }

  DriveException _parseDriveError(String body, int status) {
    String? reason;
    String message = status == HttpStatus.notFound
        ? 'Risorsa non trovata su Google Drive'
        : 'Google Drive ha risposto con HTTP $status';

    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, Object?>) {
          final err = decoded['error'];
          if (err is Map<String, Object?>) {
            final msg = err['message'];
            if (msg is String && msg.isNotEmpty) {
              message = msg;
            }
            final errors = err['errors'];
            if (errors is List && errors.isNotEmpty) {
              final first = errors.first;
              if (first is Map<String, Object?>) {
                final r = first['reason'];
                if (r is String && r.isNotEmpty) reason = r;
              }
            }
          } else if (err is String && err.isNotEmpty) {
            message = err;
          }
        }
      } on FormatException {
        // Mantiene il messaggio HTTP predefinito se il corpo non è JSON.
      }
    }

    return DriveException(
      message,
      statusCode: status,
      reason: reason,
    );
  }

  Stream<List<int>> _watchStream(Stream<List<int>> stream) => stream.timeout(
        stallTimeout,
        onTimeout: (sink) {
          sink
            ..addError(
              const DriveException(
                'Connessione verso Google Drive in stallo',
                isTimeout: true,
              ),
            )
            ..close();
        },
      );

  Future<String> _readBody(HttpClientResponse response) =>
      utf8.decodeStream(_watchStream(response));

  Future<void> _drainResponse(HttpClientResponse response) =>
      _watchStream(response).drain<void>();

  Map<String, Object?> _decodeJsonMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, Object?>) {
      throw const DriveException('Risposta JSON non valida da Google Drive');
    }
    return decoded;
  }

  static void _abandon(HttpClientRequest request) {
    request.done.ignore();
    request.abort();
  }

  static void _throwIfCancelled(bool Function()? isCancelled) {
    if (isCancelled?.call() == true) {
      throw const DriveException(
        'Operazione su Google Drive annullata',
        reason: 'cancelled',
      );
    }
  }

  static RemoteEntry _toRemoteEntry(DriveFolderEntry entry, String relPath) =>
      RemoteEntry(
        id: entry.id,
        relativePath: relPath,
        name: entry.name,
        isDir: entry.isDir,
        mimeType: entry.mimeType,
        size: entry.size ?? 0,
        modifiedMs: entry.modifiedMs ?? 0,
        md5: entry.md5,
        version: entry.version,
        headRevisionId: entry.headRevisionId,
        ownedByMe: entry.ownedByMe,
        canTrash: entry.canTrash,
        canEdit: entry.canEdit,
        trashed: entry.trashed,
      );
}
