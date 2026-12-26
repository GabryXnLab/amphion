import 'dart:convert';

import '../core/models.dart';

/// Risultato dell'importazione di una configurazione JSON di coppie.
class ConfigImportResult {
  const ConfigImportResult({
    required this.pairs,
    this.warnings = const [],
    this.missingEmails = const [],
  });

  /// Coppie importate e rimappate agli account presenti su questo dispositivo.
  final List<SyncPairConfig> pairs;

  /// Avvisi non bloccanti riscontrati durante la lettura del backup.
  final List<String> warnings;

  /// Indirizzi email referenziati nel backup ma non collegati localmente.
  final List<String> missingEmails;
}

/// Esporta le coppie di sincronizzazione in JSON portabile tra dispositivi.
///
/// Esclude segreti, token OAuth e `startPageToken`; mantiene `accountEmail`
/// per consentire la rimappatura dell'account al momento dell'importazione.
String exportPairsToJson(List<SyncPairConfig> pairs) {
  final payload = {
    'format': 'amphion-pairs-backup',
    'version': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'pairs': pairs
        .map(
          (pair) => {
            'id': pair.id,
            'accountEmail': pair.accountEmail,
            'name': pair.name,
            'localPath': pair.localPath,
            'driveFolderId': pair.driveFolderId,
            'driveFolderName': pair.driveFolderName,
            'mode': pair.mode.name,
            'conflictStrategy': pair.conflictStrategy.name,
            'filter': pair.filter.toJson(),
            'constraints': pair.constraints.toJson(),
            'enabled': pair.enabled,
            'createdAt': pair.createdAt.toUtc().toIso8601String(),
            'updatedAt': pair.updatedAt.toUtc().toIso8601String(),
          },
        )
        .toList(),
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

/// Importa le coppie da un JSON prodotto da [exportPairsToJson], rimappando
/// ciascun `accountEmail` all'`accountId` locale tramite [emailToAccountId].
ConfigImportResult importPairsFromJson(
  String raw, {
  required Map<String, String> emailToAccountId,
}) {
  final warnings = <String>[];
  final missingEmails = <String>{};
  final pairs = <SyncPairConfig>[];

  final normalizedEmails = <String, String>{
    for (final entry in emailToAccountId.entries)
      entry.key.trim().toLowerCase(): entry.value,
  };

  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException catch (e) {
    return ConfigImportResult(
      pairs: const [],
      warnings: ['JSON non valido: ${e.message}'],
    );
  }

  if (decoded is! Map<String, dynamic>) {
    return const ConfigImportResult(
      pairs: [],
      warnings: ['Formato backup non valido: attesa radice JSON oggetto'],
    );
  }

  final rawPairs = decoded['pairs'];
  if (rawPairs is! List) {
    return const ConfigImportResult(
      pairs: [],
      warnings: ['Formato backup non valido: campo "pairs" mancante'],
    );
  }

  final now = DateTime.now().toUtc();
  for (var i = 0; i < rawPairs.length; i++) {
    final item = rawPairs[i];
    if (item is! Map<String, dynamic>) {
      warnings.add('Voce #$i ignorata: oggetto non valido');
      continue;
    }

    final email = (item['accountEmail'] as String?)?.trim() ?? '';
    final accountId = normalizedEmails[email.toLowerCase()];
    if (email.isEmpty || accountId == null) {
      if (email.isNotEmpty) missingEmails.add(email);
      warnings.add(
        'Coppia "${item['name'] ?? i}" saltata: account "$email" non collegato',
      );
      continue;
    }

    final id = (item['id'] as String?)?.trim();
    final name = (item['name'] as String?)?.trim();
    final localPath = (item['localPath'] as String?)?.trim();
    final driveFolderId = (item['driveFolderId'] as String?)?.trim();
    final driveFolderName = (item['driveFolderName'] as String?)?.trim() ?? '';

    if (id == null ||
        id.isEmpty ||
        name == null ||
        name.isEmpty ||
        localPath == null ||
        localPath.isEmpty ||
        driveFolderId == null ||
        driveFolderId.isEmpty) {
      warnings.add('Voce #$i ignorata: campi obbligatori mancanti');
      continue;
    }

    final mode = _parseEnum(
      SyncMode.values,
      item['mode'] as String?,
      SyncMode.twoWay,
      warnings,
      'modalità',
      name,
    );
    final conflictStrategy = _parseEnum(
      ConflictStrategy.values,
      item['conflictStrategy'] as String?,
      ConflictStrategy.keepBoth,
      warnings,
      'strategia conflitto',
      name,
    );

    final filterRaw = item['filter'];
    final filter = filterRaw is Map<String, dynamic>
        ? SyncFilter.fromJson(filterRaw)
        : const SyncFilter();

    final constraintsRaw = item['constraints'];
    final constraints = constraintsRaw is Map<String, dynamic>
        ? SyncConstraints.fromJson(constraintsRaw)
        : const SyncConstraints();

    final createdAt = _parseDate(item['createdAt']) ?? now;
    final updatedAt = _parseDate(item['updatedAt']) ?? now;

    pairs.add(
      SyncPairConfig(
        id: id,
        accountId: accountId,
        accountEmail: email,
        name: name,
        localPath: localPath,
        driveFolderId: driveFolderId,
        driveFolderName: driveFolderName,
        mode: mode,
        conflictStrategy: conflictStrategy,
        filter: filter,
        constraints: constraints,
        enabled: (item['enabled'] as bool?) ?? true,
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
    );
  }

  return ConfigImportResult(
    pairs: pairs,
    warnings: warnings,
    missingEmails: missingEmails.toList(),
  );
}

T _parseEnum<T extends Enum>(
  List<T> values,
  String? rawName,
  T fallback,
  List<String> warnings,
  String label,
  String pairName,
) {
  if (rawName == null) return fallback;
  for (final value in values) {
    if (value.name == rawName) return value;
  }
  warnings.add(
    'Coppia "$pairName": $label "$rawName" sconosciuta, usato ${fallback.name}',
  );
  return fallback;
}

DateTime? _parseDate(Object? raw) {
  if (raw is! String) return null;
  return DateTime.tryParse(raw)?.toUtc();
}
