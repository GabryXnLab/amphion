/// Modelli e helper per il backup delle routine sul cloud, associati a ciascun
/// dispositivo.
///
/// Riusa il formato portabile JSON di `config_backup.dart` (senza segreti né
/// `startPageToken`).
library;

import 'dart:math';

import '../core/models.dart';
import '../data/config_backup.dart';
import '../data/hestia_client.dart';

/// Chiave di persistenza dell'identità del dispositivo in `SharedPreferences`.
const String deviceIdentityPrefsKey = 'amphion_device_identity_v1';

/// Identità stabile del dispositivo corrente.
class DeviceIdentity {
  const DeviceIdentity({
    required this.deviceId,
    required this.deviceName,
    required this.updatedAt,
  });

  /// Crea una nuova identità con ID UUID v4 casuale sicuro.
  factory DeviceIdentity.generate({String deviceName = 'Smartphone'}) {
    return DeviceIdentity(
      deviceId: _generateUuidV4(),
      deviceName: deviceName,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  factory DeviceIdentity.fromJson(Map<String, Object?> json) {
    final id = (json['deviceId'] as String?)?.trim();
    final name = (json['deviceName'] as String?)?.trim();
    final updatedRaw = json['updatedAt'];
    final updatedAt = updatedRaw is String
        ? (DateTime.tryParse(updatedRaw)?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();
    return DeviceIdentity(
      deviceId: id != null && id.isNotEmpty ? id : _generateUuidV4(),
      deviceName: name != null && name.isNotEmpty ? name : 'Smartphone',
      updatedAt: updatedAt,
    );
  }

  final String deviceId;
  final String deviceName;
  final DateTime updatedAt;

  /// Primi 8 caratteri dell'ID dispositivo per visualizzazione compatta.
  String get shortId =>
      deviceId.length <= 8 ? deviceId : deviceId.substring(0, 8);

  DeviceIdentity copyWith({
    String? deviceId,
    String? deviceName,
    DateTime? updatedAt,
  }) =>
      DeviceIdentity(
        deviceId: deviceId ?? this.deviceId,
        deviceName: deviceName ?? this.deviceName,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toJson() => {
        'deviceId': deviceId,
        'deviceName': deviceName,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// Snapshot cloud delle routine salvate da un dispositivo su Hestia.
class DeviceRoutineBackup {
  const DeviceRoutineBackup({
    required this.deviceId,
    required this.deviceName,
    required this.updatedAt,
    required this.pairCount,
    required this.pairsJson,
  });

  factory DeviceRoutineBackup.fromHestiaRecord(
    HestiaDeviceRoutineRecord record,
  ) =>
      DeviceRoutineBackup(
        deviceId: record.deviceId,
        deviceName: record.deviceName,
        updatedAt: record.updatedAt,
        pairCount: record.pairCount,
        pairsJson: record.pairsJson,
      );

  final String deviceId;
  final String deviceName;
  final DateTime updatedAt;
  final int pairCount;
  final String pairsJson;
}

/// Serializza le coppie nel formato portabile JSON (senza segreti né
/// `startPageToken`).
String serializePairsForCloud(List<SyncPairConfig> pairs) =>
    exportPairsToJson(pairs);

/// Ripristina le coppie di un [DeviceRoutineBackup] rimappando ogni
/// `accountEmail` sull'`accountId` locale tramite [emailToAccountId].
ConfigImportResult restoreFromBackup({
  required DeviceRoutineBackup backup,
  required Map<String, String> emailToAccountId,
}) =>
    importPairsFromJson(
      backup.pairsJson,
      emailToAccountId: emailToAccountId,
    );

String _generateUuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).toList(growable: false);
  return '${h.sublist(0, 4).join()}-'
      '${h.sublist(4, 6).join()}-'
      '${h.sublist(6, 8).join()}-'
      '${h.sublist(8, 10).join()}-'
      '${h.sublist(10, 16).join()}';
}
