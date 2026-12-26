import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/result.dart';
import 'package:amphion/src/drive/drive_client.dart';
import 'package:amphion/src/drive/drive_models.dart';

Future<void> _sendJson(
  HttpResponse response,
  int statusCode,
  Map<String, Object?> body, {
  Map<String, String> headers = const {},
}) async {
  response.statusCode = statusCode;
  response.headers.contentType = ContentType.json;
  headers.forEach(response.headers.set);
  response.write(jsonEncode(body));
  await response.close();
}

Future<List<int>> _readBytes(HttpRequest request) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in request) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}

void main() {
  late HttpServer server;
  late String baseUrl;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUrl = 'http://${server.address.address}:${server.port}';
  });

  tearDown(() async {
    await server.close(force: true);
  });

  group('listRecursiveBfs', () {
    test('scansiona cartelle annidate e rileva nomi duplicati nella stessa cartella', () async {
      server.listen((request) async {
        final path = request.uri.path;
        if (path == '/drive/v3/files/root') {
          await _sendJson(request.response, HttpStatus.ok, {
            'id': 'root',
            'name': 'Root',
            'mimeType': driveFolderMime,
          });
          return;
        }
        if (path == '/drive/v3/files') {
          final q = request.uri.queryParameters['q'] ?? '';
          if (q.contains("'root'")) {
            await _sendJson(request.response, HttpStatus.ok, {
              'files': [
                {
                  'id': 'sub-1',
                  'name': 'Album',
                  'mimeType': driveFolderMime,
                },
                {
                  'id': 'f-dup-1',
                  'name': 'report.txt',
                  'mimeType': 'text/plain',
                  'size': '10',
                },
                {
                  'id': 'f-dup-2',
                  'name': 'report.txt',
                  'mimeType': 'text/plain',
                  'size': '12',
                },
              ],
            });
            return;
          }
          if (q.contains("'sub-1'")) {
            await _sendJson(request.response, HttpStatus.ok, {
              'files': [
                {
                  'id': 'f-img',
                  'name': 'foto.jpg',
                  'mimeType': 'image/jpeg',
                  'size': '1024',
                },
              ],
            });
            return;
          }
        }
        await _sendJson(request.response, HttpStatus.notFound, {});
      });

      final client = DriveClient(
        baseUrl: baseUrl,
        uploadBaseUrl: baseUrl,
        tokenProvider: ({bool forceRefresh = false}) async => 'tok-ok',
      );
      addTearDown(client.close);

      final result = await client.listRecursiveBfs('root');

      expect(result.rootState, equals(ReadState.present));
      expect(
        result.entries.map((e) => e.relativePath),
        containsAll(['Album', 'Album/foto.jpg', 'report.txt']),
      );
      expect(result.collisions, contains('report.txt'));
      expect(
        result.warnings.any((w) => w.contains('Nome duplicato')),
        isTrue,
      );
    });
  });

  group('uploadResumable', () {
    test('gestisce 308 Resume Incomplete con Range: bytes=0-262143 e completa al secondo chunk', () async {
      const firstChunkSize = 262144; // 256 KiB
      const totalSize = firstChunkSize + 1000;
      final payload = Uint8List.fromList(
        List<int>.generate(totalSize, (i) => i % 251),
      );
      final receivedRanges = <String?>[];
      final receivedBytes = <int>[];

      server.listen((request) async {
        if (request.method == 'POST' &&
            request.uri.path == '/upload/drive/v3/files') {
          await _readBytes(request);
          request.response.statusCode = HttpStatus.ok;
          request.response.headers.set(
            HttpHeaders.locationHeader,
            '$baseUrl/upload/session/abc',
          );
          await request.response.close();
          return;
        }
        if (request.method == 'PUT' &&
            request.uri.path == '/upload/session/abc') {
          receivedRanges.add(request.headers.value(HttpHeaders.contentRangeHeader));
          final chunk = await _readBytes(request);
          receivedBytes.addAll(chunk);

          if (receivedRanges.length == 1) {
            request.response.statusCode = 308;
            request.response.headers.set(
              HttpHeaders.rangeHeader,
              'bytes=0-262143',
            );
            await request.response.close();
            return;
          }

          await _sendJson(request.response, HttpStatus.ok, {
            'id': 'uploaded-1',
            'name': 'grande.bin',
            'mimeType': 'application/octet-stream',
            'size': '$totalSize',
          });
          return;
        }
        await _sendJson(request.response, HttpStatus.notFound, {});
      });

      final client = DriveClient(
        baseUrl: baseUrl,
        uploadBaseUrl: baseUrl,
        resumableChunkSize: firstChunkSize,
        tokenProvider: ({bool forceRefresh = false}) async => 'tok-ok',
      );
      addTearDown(client.close);

      final progress = <(int, int)>[];
      final entry = await client.uploadResumable(
        name: 'grande.bin',
        parentId: 'root',
        totalSize: totalSize,
        openFromOffset: (offset) => Stream.value(payload.sublist(offset)),
        onProgress: (sent, total) => progress.add((sent, total)),
      );

      expect(entry.id, equals('uploaded-1'));
      expect(receivedRanges, equals([
        'bytes 0-262143/$totalSize',
        'bytes 262144-${totalSize - 1}/$totalSize',
      ]));
      expect(receivedBytes, equals(payload));
      expect(progress, contains((firstChunkSize, totalSize)));
      expect(progress.last, equals((totalSize, totalSize)));
    });

    test('ricrea la sessione quando riceve 410 Gone sul PUT dei chunk', () async {
      var sessionCount = 0;
      final payload = Uint8List.fromList(List<int>.filled(128, 7));

      server.listen((request) async {
        if (request.method == 'POST' &&
            request.uri.path == '/upload/drive/v3/files') {
          await _readBytes(request);
          sessionCount++;
          request.response.statusCode = HttpStatus.ok;
          request.response.headers.set(
            HttpHeaders.locationHeader,
            '$baseUrl/upload/session/s$sessionCount',
          );
          await request.response.close();
          return;
        }
        if (request.method == 'PUT' && request.uri.path == '/upload/session/s1') {
          await _readBytes(request);
          await _sendJson(request.response, HttpStatus.gone, {
            'error': {'message': 'Sessione scaduta'},
          });
          return;
        }
        if (request.method == 'PUT' && request.uri.path == '/upload/session/s2') {
          await _readBytes(request);
          await _sendJson(request.response, HttpStatus.created, {
            'id': 'uploaded-after-410',
            'name': 'retry.bin',
            'mimeType': 'application/octet-stream',
            'size': '${payload.length}',
          });
          return;
        }
        await _sendJson(request.response, HttpStatus.notFound, {});
      });

      final client = DriveClient(
        baseUrl: baseUrl,
        uploadBaseUrl: baseUrl,
        tokenProvider: ({bool forceRefresh = false}) async => 'tok-ok',
      );
      addTearDown(client.close);

      final entry = await client.uploadResumable(
        name: 'retry.bin',
        parentId: 'root',
        totalSize: payload.length,
        openFromOffset: (offset) => Stream.value(payload.sublist(offset)),
      );

      expect(sessionCount, equals(2));
      expect(entry.id, equals('uploaded-after-410'));
    });
  });

  group('gestione errori HTTP e refresh token', () {
    test('storageQuotaExceeded (403) non viene mai ritentato', () async {
      var requestCount = 0;

      server.listen((request) async {
        requestCount++;
        await _readBytes(request);
        await _sendJson(request.response, HttpStatus.forbidden, {
          'error': {
            'message': 'Spazio esaurito',
            'errors': [
              {'reason': 'storageQuotaExceeded'},
            ],
          },
        });
      });

      final client = DriveClient(
        baseUrl: baseUrl,
        uploadBaseUrl: baseUrl,
        maxRetries: 5,
        random: Random(1),
        tokenProvider: ({bool forceRefresh = false}) async => 'tok-ok',
      );
      addTearDown(client.close);

      await expectLater(
        () => client.createFolder('Nuova', 'root'),
        throwsA(
          isA<DriveException>()
              .having((e) => e.statusCode, 'statusCode', HttpStatus.forbidden)
              .having((e) => e.isStorageQuotaExceeded, 'isStorageQuotaExceeded', isTrue)
              .having((e) => e.isRetryable, 'isRetryable', isFalse),
        ),
      );
      expect(requestCount, equals(1));
    });

    test('401 Unauthorized chiama tokenProvider(forceRefresh: true) una sola volta e ritenta', () async {
      final refreshCalls = <bool>[];
      final authHeaders = <String?>[];

      server.listen((request) async {
        authHeaders.add(request.headers.value(HttpHeaders.authorizationHeader));
        if (authHeaders.length == 1) {
          await _sendJson(request.response, HttpStatus.unauthorized, {
            'error': {'message': 'Token scaduto'},
          });
          return;
        }
        await _sendJson(request.response, HttpStatus.ok, {
          'startPageToken': 'page-42',
        });
      });

      final client = DriveClient(
        baseUrl: baseUrl,
        uploadBaseUrl: baseUrl,
        tokenProvider: ({bool forceRefresh = false}) async {
          refreshCalls.add(forceRefresh);
          return forceRefresh ? 'tok-fresh' : 'tok-stale';
        },
      );
      addTearDown(client.close);

      final token = await client.getStartPageToken();

      expect(token, equals('page-42'));
      expect(refreshCalls, equals([false, true]));
      expect(authHeaders, equals(['Bearer tok-stale', 'Bearer tok-fresh']));
    });
  });
}
