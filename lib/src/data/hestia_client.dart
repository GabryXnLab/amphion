/// Adattatore Amphion sopra il client condiviso `metron_hestia`.
///
/// Riesporta client, tipi auth e identità dispositivo da `metron_hestia` e
/// aggiunge gli helper specifici per la tabella PostgREST
/// `/rest/v1/amphion_device_routines`.
library;

import 'dart:convert';

import 'package:metron_hestia/metron_hestia.dart';

export 'package:metron_hestia/metron_hestia.dart' hide DeviceIdentity;

/// Alias di compatibilità verso il tipo condiviso [HestiaAuthResult].
typedef HestiaAuthOutcome = HestiaAuthResult;

/// Chiave di persistenza della sessione Hestia in `SharedPreferences`.
///
/// Nota: su mobile si potrà migrare questa chiave a `flutter_secure_storage`
/// per cifrare access/refresh token nel keystore di sistema.
const String hestiaSessionPrefsKey = 'amphion_hestia_session_v1';

/// Nome della tabella PostgREST che ospita i backup delle routine per device.
const String amphionDeviceRoutinesTable = 'amphion_device_routines';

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

/// Operazioni specifiche di Amphion sulla tabella `amphion_device_routines`.
extension AmphionDeviceRoutinesX on HestiaClient {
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
    final now = (updatedAt ?? DateTime.now()).toUtc();

    final saved = await upsertRow(
      table: amphionDeviceRoutinesTable,
      accessToken: accessToken,
      onConflict: 'user_id,device_id',
      row: {
        'user_id': userId,
        'device_id': deviceId,
        'device_name': deviceName,
        'pair_count': pairCount,
        'pairs_json': decodedPairs,
        'updated_at': now.toIso8601String(),
      },
    );

    if (saved != null) {
      return HestiaDeviceRoutineRecord.fromJson(saved);
    }

    return HestiaDeviceRoutineRecord(
      deviceId: deviceId,
      deviceName: deviceName,
      pairCount: pairCount,
      pairsJson: pairsJson,
      updatedAt: now,
    );
  }

  /// Elenca tutti i dispositivi salvati per l'utente autenticato.
  Future<List<HestiaDeviceRoutineRecord>> listDeviceRoutines({
    required String accessToken,
  }) async {
    final rows = await selectRows(
      table: amphionDeviceRoutinesTable,
      accessToken: accessToken,
      select: 'device_id,device_name,pair_count,pairs_json,updated_at',
      order: 'updated_at.desc',
    );
    return [for (final row in rows) HestiaDeviceRoutineRecord.fromJson(row)];
  }

  /// Elimina il backup remoto associato a [deviceId].
  Future<void> deleteDeviceRoutines({
    required String accessToken,
    required String deviceId,
  }) async {
    await deleteRows(
      table: amphionDeviceRoutinesTable,
      accessToken: accessToken,
      filters: {'device_id': 'eq.$deviceId'},
    );
  }
}
