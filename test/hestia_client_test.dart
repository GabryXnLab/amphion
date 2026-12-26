import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/models.dart';
import 'package:amphion/src/data/hestia_client.dart';
import 'package:amphion/src/drive/cloud_routines.dart';

Future<void> _sendJson(
  HttpResponse response,
  int statusCode,
  Object body, {
  Map<String, String> headers = const {},
}) async {
  response.statusCode = statusCode;
  response.headers.contentType = ContentType.json;
  headers.forEach(response.headers.set);
  response.write(jsonEncode(body));
  await response.close();
}

Future<Map<String, Object?>> _readJsonMap(HttpRequest request) async {
  final raw = await utf8.decodeStream(request);
  final decoded = jsonDecode(raw);
  return decoded is Map<String, Object?> ? decoded : const {};
}

void main() {
  late HttpServer server;
  late HestiaClient client;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final baseUrl = 'http://${server.address.address}:${server.port}';
    client = HestiaClient(
      config: HestiaConfig(
        url: baseUrl,
        anonKey: 'anon-test-key',
      ),
    );
  });

  tearDown(() async {
    client.close(force: true);
    await server.close(force: true);
  });

  group('GoTrue auth', () {
    test('signUp restituisce sessione se autoconferma', () async {
      server.listen((request) async {
        expect(request.method, equals('POST'));
        expect(request.uri.path, equals('/auth/v1/signup'));
        expect(request.headers.value('apikey'), equals('anon-test-key'));
        final body = await _readJsonMap(request);
        expect(body['email'], equals('mario@example.org'));
        expect(body['password'], equals('Password123!'));
        await _sendJson(request.response, HttpStatus.ok, {
          'access_token': 'acc-1',
          'refresh_token': 'ref-1',
          'expires_in': 3600,
          'user': {
            'id': 'user-1',
            'email': 'mario@example.org',
            'identities': [
              {'provider': 'email'},
            ],
          },
        });
      });

      final outcome = await client.signUp(
        email: 'mario@example.org',
        password: 'Password123!',
      );
      expect(outcome.needsEmailConfirmation, isFalse);
      expect(outcome.session?.accessToken, equals('acc-1'));
      expect(outcome.session?.user.id, equals('user-1'));
      expect(outcome.session?.user.hasEmailPasswordIdentity, isTrue);
    });

    test('signUp senza sessione richiede conferma email', () async {
      server.listen((request) async {
        await _sendJson(request.response, HttpStatus.ok, {
          'id': 'user-2',
          'email': 'anna@example.org',
        });
      });

      final outcome = await client.signUp(
        email: 'anna@example.org',
        password: 'Password123!',
      );
      expect(outcome.needsEmailConfirmation, isTrue);
      expect(outcome.user?.email, equals('anna@example.org'));
    });

    test('signInWithPassword restituisce sessione', () async {
      server.listen((request) async {
        expect(request.method, equals('POST'));
        expect(request.uri.path, equals('/auth/v1/token'));
        expect(request.uri.queryParameters['grant_type'], equals('password'));
        final body = await _readJsonMap(request);
        expect(body['email'], equals('mario@example.org'));
        await _sendJson(request.response, HttpStatus.ok, {
          'access_token': 'acc-login',
          'refresh_token': 'ref-login',
          'expires_in': 3600,
          'user': {
            'id': 'user-1',
            'email': 'mario@example.org',
          },
        });
      });

      final session = await client.signInWithPassword(
        email: 'mario@example.org',
        password: 'Password123!',
      );
      expect(session.accessToken, equals('acc-login'));
      expect(session.refreshToken, equals('ref-login'));
      expect(session.user.email, equals('mario@example.org'));
    });

    test('429 con Retry-After restituisce rateLimited', () async {
      server.listen((request) async {
        await _sendJson(
          request.response,
          HttpStatus.tooManyRequests,
          {
            'error_code': 'over_request_rate_limit',
            'msg': 'Troppi tentativi falliti',
          },
          headers: const {'Retry-After': '120'},
        );
      });

      expect(
        () => client.signInWithPassword(
          email: 'mario@example.org',
          password: 'wrong',
        ),
        throwsA(
          isA<HestiaException>()
              .having((e) => e.kind, 'kind', HestiaErrorKind.rateLimited)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 120),
        ),
      );
    });
  });

  group('PostgREST amphion_device_routines', () {
    test('upsertDeviceRoutines invia Prefer, Authorization e payload pulito', () async {
      final now = DateTime.utc(2026, 12, 26, 12, 0);
      final pair = SyncPairConfig(
        id: 'pair-1',
        accountId: 'local-acc-1',
        accountEmail: 'mario@gmail.com',
        name: 'Foto',
        localPath: '/storage/emulated/0/DCIM',
        driveFolderId: 'drive-folder-1',
        driveFolderName: 'Foto Backup',
        mode: SyncMode.twoWay,
        conflictStrategy: ConflictStrategy.keepBoth,
        filter: const SyncFilter(),
        constraints: const SyncConstraints(),
        startPageToken: 'secret-token-should-not-leak',
        enabled: true,
        createdAt: now,
        updatedAt: now,
      );
      final pairsJson = serializePairsForCloud([pair]);
      expect(pairsJson, isNot(contains('secret-token-should-not-leak')));

      server.listen((request) async {
        expect(request.method, equals('POST'));
        expect(request.uri.path, equals('/rest/v1/amphion_device_routines'));
        expect(
          request.uri.queryParameters['on_conflict'],
          equals('user_id,device_id'),
        );
        expect(
          request.headers.value('Prefer'),
          equals('resolution=merge-duplicates,return=representation'),
        );
        expect(
          request.headers.value(HttpHeaders.authorizationHeader),
          equals('Bearer acc-login'),
        );
        expect(request.headers.value('apikey'), equals('anon-test-key'));

        final body = await _readJsonMap(request);
        expect(body['user_id'], equals('user-1'));
        expect(body['device_id'], equals('dev-1'));
        expect(body['device_name'], equals('Pixel 9'));
        expect(body['pair_count'], equals(1));
        expect(jsonEncode(body['pairs_json']), isNot(contains('startPageToken')));

        await _sendJson(request.response, HttpStatus.created, [
          {
            'device_id': 'dev-1',
            'device_name': 'Pixel 9',
            'pair_count': 1,
            'pairs_json': body['pairs_json'],
            'updated_at': now.toIso8601String(),
          },
        ]);
      });

      final saved = await client.upsertDeviceRoutines(
        accessToken: 'acc-login',
        userId: 'user-1',
        deviceId: 'dev-1',
        deviceName: 'Pixel 9',
        pairsJson: pairsJson,
        pairCount: 1,
        updatedAt: now,
      );
      expect(saved.deviceId, equals('dev-1'));
      expect(saved.deviceName, equals('Pixel 9'));
      expect(saved.pairCount, equals(1));

      final restored = restoreFromBackup(
        backup: DeviceRoutineBackup.fromHestiaRecord(saved),
        emailToAccountId: const {'mario@gmail.com': 'new-local-acc-99'},
      );
      expect(restored.pairs, hasLength(1));
      expect(restored.pairs.first.accountId, equals('new-local-acc-99'));
      expect(restored.pairs.first.startPageToken, isNull);
    });

    test('listDeviceRoutines restituisce più dispositivi', () async {
      server.listen((request) async {
        expect(request.method, equals('GET'));
        expect(request.uri.path, equals('/rest/v1/amphion_device_routines'));
        await _sendJson(request.response, HttpStatus.ok, [
          {
            'device_id': 'dev-1',
            'device_name': 'Smartphone',
            'pair_count': 2,
            'pairs_json': {'pairs': []},
            'updated_at': '2026-12-26T10:00:00Z',
          },
          {
            'device_id': 'dev-2',
            'device_name': 'Tablet',
            'pair_count': 1,
            'pairs_json': {'pairs': []},
            'updated_at': '2026-12-25T10:00:00Z',
          },
        ]);
      });

      final records = await client.listDeviceRoutines(accessToken: 'acc-login');
      expect(records, hasLength(2));
      expect(records[0].deviceId, equals('dev-1'));
      expect(records[1].deviceName, equals('Tablet'));
    });

    test('deleteDeviceRoutines invia DELETE filtrato per device_id', () async {
      server.listen((request) async {
        expect(request.method, equals('DELETE'));
        expect(request.uri.path, equals('/rest/v1/amphion_device_routines'));
        expect(request.uri.queryParameters['device_id'], equals('eq.dev-2'));
        request.response.statusCode = HttpStatus.noContent;
        await request.response.close();
      });

      await client.deleteDeviceRoutines(
        accessToken: 'acc-login',
        deviceId: 'dev-2',
      );
    });

    test('PGRST205 mappa a HestiaErrorKind.unavailable', () async {
      server.listen((request) async {
        await _sendJson(request.response, HttpStatus.notFound, {
          'code': 'PGRST205',
          'message':
              'Could not find the table \'public.amphion_device_routines\' in the schema cache',
        });
      });

      expect(
        () => client.listDeviceRoutines(accessToken: 'acc-login'),
        throwsA(
          isA<HestiaException>()
              .having((e) => e.kind, 'kind', HestiaErrorKind.unavailable)
              .having((e) => e.code, 'code', 'PGRST205'),
        ),
      );
    });

    test('42501 mappa a HestiaErrorKind.forbidden (accesso negato RLS)', () async {
      server.listen((request) async {
        await _sendJson(request.response, HttpStatus.forbidden, {
          'code': '42501',
        });
      });

      expect(
        () => client.listDeviceRoutines(accessToken: 'acc-login'),
        throwsA(
          isA<HestiaException>()
              .having((e) => e.kind, 'kind', HestiaErrorKind.forbidden)
              .having((e) => e.code, 'code', '42501')
              .having((e) => e.isForbidden, 'isForbidden', isTrue)
              .having((e) => e.isUnavailable, 'isUnavailable', isFalse)
              .having(
                (e) => e.message,
                'message',
                contains('Accesso negato'),
              ),
        ),
      );
    });

    test('401 mappa a HestiaErrorKind.signedOut', () async {
      server.listen((request) async {
        await _sendJson(request.response, HttpStatus.unauthorized, {
          'message': 'JWT expired',
        });
      });

      expect(
        () => client.listDeviceRoutines(accessToken: 'expired'),
        throwsA(
          isA<HestiaException>()
              .having((e) => e.kind, 'kind', HestiaErrorKind.signedOut),
        ),
      );
    });
  });
}
