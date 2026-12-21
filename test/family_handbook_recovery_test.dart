import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_recovery.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test(
    'encrypted backup requires both factors and never overwrites a newer vault',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'family-recovery',
      );
      addTearDown(db.close);
      final sourceStore = RepositoryFamilyDevice(Future.value(db), 'source');
      final backupStore = RepositoryFamilyDevice(Future.value(db), 'backup');
      final source = RepositoryFamilyVault(
        'same-owner',
        sourceStore,
        sourceStore,
      );
      final backupDevice = RepositoryFamilyVault(
        'same-owner',
        backupStore,
        backupStore,
      );
      addTearDown(source.clearSessionKey);
      addTearDown(backupDevice.clearSessionKey);
      const location = FamilyStorage.device;
      const original = 'original-test-password';
      const replacement = 'replacement-test-password';
      final date = DateTime(2026, 12, 21);
      void guard() {}
      await source.create(location, original, guard);
      final entry = await source.save(
        location,
        FamilyRecord(
          id: 'unique-test-record',
          templateId: 'family',
          recordDate: date,
          createdAt: date,
          updatedAt: date,
          values: const {'note': 'private test message'},
        ),
        null,
        guard,
      );
      final factor = List.filled(72, 'a').join();
      late Uint8List deviceSecret;
      final backup = await source.createRecoveryBackup(
        location,
        List.filled(64, 'b').join(),
        (_, _) async => factor,
        (key) async {
          deviceSecret = Uint8List.fromList(key);
          return Uint8List.fromList([1, 2, 3]);
        },
        guard,
      );
      final serialized = backup.encode();
      expect(utf8.decode(serialized), isNot(contains('private test message')));
      final imported = FamilyRecoveryBackup.decode(serialized);
      var prompts = 0;
      Future<Uint8List> unlockDevice(Uint8List ciphertext) async {
        prompts++;
        expect(ciphertext, [1, 2, 3]);
        return Uint8List.fromList(deviceSecret);
      }

      await expectLater(
        backupDevice.restoreRecoveryBackup(
          location,
          imported,
          List.filled(72, 'c').join(),
          unlockDevice,
          replacement,
          guard,
        ),
        throwsA(anything),
      );
      expect(prompts, 0);
      await expectLater(
        backupDevice.restoreRecoveryBackup(
          location,
          imported,
          factor,
          (_) async => throw StateError('cancelled'),
          replacement,
          guard,
        ),
        throwsStateError,
      );
      expect(await backupDevice.exists(location), isFalse);
      await source.delete(location, entry, guard);
      await expectLater(
        source.restoreRecoveryBackup(
          location,
          imported,
          factor,
          unlockDevice,
          replacement,
          guard,
        ),
        throwsA(
          isA<FamilyVaultException>().having(
            (e) => e.reason,
            'reason',
            FamilyVaultError.conflict,
          ),
        ),
      );
      expect(prompts, 0);
      expect(await source.list(location, original, guard), isEmpty);
      await backupDevice.restoreRecoveryBackup(
        location,
        imported,
        factor,
        unlockDevice,
        replacement,
        guard,
      );
      await expectLater(
        backupDevice.list(location, original, guard),
        throwsA(isA<FamilyVaultException>()),
      );
      final rows = await backupDevice.list(location, replacement, guard);
      final restored = await backupDevice.read(location, rows.single, guard);
      expect(restored.values['note'], 'private test message');
    },
  );
}
