import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:sembast/sembast_io.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'reopening the on-disk database keeps both accounts and their PINs',
    () async {
      final directory = await Directory.systemTemp.createTemp('life_pilot_');
      final path =
          '${directory.path}${Platform.pathSeparator}life_pilot_local.db';
      addTearDown(() async {
        await databaseFactoryIo.deleteDatabase(path);
        await directory.delete();
      });
      const accounts = {
        'alice@example.test': '12345678',
        'bob@example.test': '23456789',
      };
      final first = await databaseFactoryIo.openDatabase(path);
      try {
        final store = LocalDataStore.withDatabase(first);
        final profiles = RepositoryOfflineProfiles(store);
        for (final account in accounts.entries) {
          await store.setPreferredLocation(
            account.key,
            DataStorageLocation.local,
          );
          await profiles.enroll(
            account: account.key,
            userId: 'id:${account.key}',
            pin: account.value,
            planEnd: null,
            isCurrent: () => true,
          );
          await store.put(
            owner: account.key,
            resource: TableNames.memoryTrace,
            id: 'same-id',
            data: {'id': 'same-id', 'name': account.key},
          );
        }
      } finally {
        await first.close();
      }

      final reopened = await databaseFactoryIo.openDatabase(path);
      try {
        final store = LocalDataStore.withDatabase(reopened);
        final profiles = RepositoryOfflineProfiles(store);
        for (final account in accounts.entries) {
          expect(
            await store.preferredLocation(account.key),
            DataStorageLocation.local,
          );
          expect(
            (await profiles.unlock(account.key, account.value))?.account,
            account.key,
          );
          final row = await store.readOnlyRow(
            owner: account.key,
            resource: TableNames.memoryTrace,
            id: 'same-id',
          );
          expect(row?['name'], account.key);
        }
      } finally {
        await reopened.close();
      }
    },
  );
}
