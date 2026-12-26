import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/models.dart';
import 'package:amphion/src/data/config_backup.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 1, 8, 30, 0);
  final updatedAt = DateTime.utc(2026, 12, 26, 12, 0, 0);

  SyncPairConfig makePair({
    required String id,
    required String email,
    String? startPageToken,
  }) =>
      SyncPairConfig(
        id: id,
        accountId: 'local-$id',
        accountEmail: email,
        name: 'Coppia $id',
        localPath: '/storage/emulated/0/$id',
        driveFolderId: 'folder-$id',
        driveFolderName: 'Folder $id',
        mode: SyncMode.uploadMirror,
        conflictStrategy: ConflictStrategy.keepNewest,
        filter: const SyncFilter(
          excludeExtensions: ['tmp'],
          skipHidden: false,
        ),
        constraints: const SyncConstraints(
          wifiOnly: false,
          maxDeleteCount: 40,
          maxDeletePercent: 0.35,
        ),
        enabled: true,
        startPageToken: startPageToken,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  group('exportPairsToJson / importPairsFromJson', () {
    test('export esclude startPageToken e mantiene accountEmail e configurazione', () {
      final raw = exportPairsToJson([
        makePair(
          id: 'p1',
          email: 'alice@example.com',
          startPageToken: 'secret-page-token-999',
        ),
      ]);

      expect(raw, isNot(contains('secret-page-token-999')));
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['format'], equals('amphion-pairs-backup'));
      expect(decoded['version'], equals(1));

      final pairs = decoded['pairs'] as List<dynamic>;
      expect(pairs, hasLength(1));
      final first = pairs.first as Map<String, dynamic>;
      expect(first.containsKey('startPageToken'), isFalse);
      expect(first['accountEmail'], equals('alice@example.com'));
      expect(first['mode'], equals('uploadMirror'));
      expect(first['conflictStrategy'], equals('keepNewest'));
    });

    test('import rimappa accountEmail -> accountId e riporta missingEmails', () {
      final raw = exportPairsToJson([
        makePair(id: 'p1', email: 'Alice@Example.com', startPageToken: 'tok-1'),
        makePair(id: 'p2', email: 'bob@example.com', startPageToken: 'tok-2'),
      ]);

      final result = importPairsFromJson(
        raw,
        emailToAccountId: const {
          'alice@example.com': 'device-acc-alice',
        },
      );

      expect(result.pairs, hasLength(1));
      final imported = result.pairs.single;
      expect(imported.id, equals('p1'));
      expect(imported.accountId, equals('device-acc-alice'));
      expect(imported.accountEmail, equals('Alice@Example.com'));
      expect(imported.startPageToken, isNull);
      expect(imported.mode, equals(SyncMode.uploadMirror));
      expect(imported.conflictStrategy, equals(ConflictStrategy.keepNewest));
      expect(imported.filter.excludeExtensions, equals(['tmp']));
      expect(imported.filter.skipHidden, isFalse);
      expect(imported.constraints.maxDeleteCount, equals(40));

      expect(result.missingEmails, equals(['bob@example.com']));
      expect(result.warnings, isNotEmpty);
    });

    test('import gestisce JSON non valido senza eccezioni', () {
      final result = importPairsFromJson(
        '{not-valid-json',
        emailToAccountId: const {},
      );

      expect(result.pairs, isEmpty);
      expect(result.missingEmails, isEmpty);
      expect(result.warnings.single, contains('JSON non valido'));
    });
  });
}
