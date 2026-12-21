import 'dart:convert';

import 'package:flutter/foundation.dart';

const familyBackupMaxBytes = 8 * 1024 * 1024;

final class FamilyRecoveryBackup {
  const FamilyRecoveryBackup({
    required this.id,
    required this.vault,
    required this.revision,
    required this.fingerprint,
    required this.cloud,
    required this.createdAt,
    required this.envelope,
  });

  final String id, vault, revision, fingerprint, envelope;
  final bool cloud;
  final DateTime createdAt;

  String get scope =>
      'trusted-android-v1/$id/$vault/$revision/$fingerprint/'
      '${cloud ? 'cloud' : 'device'}/${createdAt.toUtc().toIso8601String()}';

  Uint8List encode() {
    final bytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'schema': 1,
          'id': id,
          'vault': vault,
          'revision': revision,
          'device': fingerprint,
          'cloud': cloud,
          'createdAt': createdAt.toUtc().toIso8601String(),
          'envelope': envelope,
        }),
      ),
    );
    if (bytes.length > familyBackupMaxBytes) {
      throw const FormatException('Recovery backup is too large');
    }
    return bytes;
  }

  factory FamilyRecoveryBackup.decode(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > familyBackupMaxBytes) {
      throw const FormatException('Invalid recovery backup size');
    }
    final row = jsonDecode(utf8.decode(bytes));
    final uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    );
    if (row is! Map<String, dynamic> ||
        row['schema'] != 1 ||
        !['id', 'vault', 'revision'].every(
          (key) => row[key] is String && uuid.hasMatch(row[key] as String),
        ) ||
        row['device'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(row['device'] as String) ||
        row['cloud'] is! bool ||
        row['createdAt'] is! String ||
        row['envelope'] is! String ||
        (row['envelope'] as String).isEmpty) {
      throw const FormatException('Invalid recovery backup');
    }
    return FamilyRecoveryBackup(
      id: row['id'] as String,
      vault: row['vault'] as String,
      revision: row['revision'] as String,
      fingerprint: row['device'] as String,
      cloud: row['cloud'] as bool,
      createdAt: DateTime.parse(row['createdAt'] as String).toUtc(),
      envelope: row['envelope'] as String,
    );
  }
}
