import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test(
    'currency change recalculates only its balance and clears the old rate',
    () async {
      final database = await databaseFactoryMemory.openDatabase(
        'account-currency-switch',
      );
      addTearDown(database.close);
      final store = LocalDataStore.withDatabase(database);
      const owner = 'alice@example.test';
      for (final user in [owner, 'other@example.test']) {
        await store.put(
          owner: user,
          resource: TableNames.accountingAccount,
          id: 'a',
          data: {
            'id': 'a',
            'account': 'Wallet',
            'is_valid': true,
            'main_currency': 'TWD',
            'balance': 800,
            'exchange_rate': 32,
          },
        );
      }
      for (final (id, currency, value) in [
        ('twd', 'TWD', 800),
        ('usd-in', 'USD', 20),
        ('usd-out', 'USD', -3),
      ]) {
        await store.put(
          owner: owner,
          resource: TableNames.accountingDetail,
          id: id,
          data: {
            'id': id,
            'account_id': 'a',
            'date': '2026-12-07',
            'type': 'balance',
            'currency': currency,
            'value': value,
          },
        );
      }
      final before = await store.readOnlyRows(
        owner: owner,
        resource: TableNames.accountingDetail,
      );
      expect(
        await store.switchAccountingCurrency(
          owner: owner,
          id: 'a',
          currency: 'USD',
          assertCurrent: () {},
        ),
        isTrue,
      );
      final updated = (await store.readOnlyRow(
        owner: owner,
        resource: TableNames.accountingAccount,
        id: 'a',
      ))!;
      expect(updated['main_currency'], 'USD');
      expect(updated['balance'], 17);
      expect(updated['exchange_rate'], isNull);
      expect(
        await store.readOnlyRows(
          owner: owner,
          resource: TableNames.accountingDetail,
        ),
        before,
      );
      final other = (await store.readOnlyRow(
        owner: 'other@example.test',
        resource: TableNames.accountingAccount,
        id: 'a',
      ))!;
      expect(other['main_currency'], 'TWD');
      await expectLater(
        store.switchAccountingCurrency(
          owner: owner,
          id: 'a',
          currency: 'TWD',
          assertCurrent: () => throw StateError('locked'),
        ),
        throwsStateError,
      );
      expect(
        (await store.readOnlyRow(
          owner: owner,
          resource: TableNames.accountingAccount,
          id: 'a',
        ))?['main_currency'],
        'USD',
      );
    },
  );
}
