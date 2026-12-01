import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  const owner = 'owner@example.com';

  test(
    'ledger totals batch mixes cached, missing, and zero-value keys',
    () async {
      final database = await databaseFactoryMemory.openDatabase(
        'ledger-totals',
      );
      addTearDown(database.close);
      final store = LocalDataStore.withDatabase(database);
      Future<void> put(String id, String currency, num value) => store.put(
        owner: owner,
        resource: 'accounting_detail',
        id: id,
        data: {
          'id': id,
          'account_id': 'a',
          'currency': currency,
          'value': value,
        },
      );
      Future<Map<(String, String?), num>> totals(
        List<({String accountId, String? currency})> accounts,
      ) => store.ledgerTotals(
        owner: owner,
        resource: 'accounting_detail',
        accounts: accounts,
      );
      const twd = (accountId: 'a', currency: 'TWD');
      const usd = (accountId: 'a', currency: 'USD');
      const empty = (accountId: 'empty', currency: 'TWD');
      await put('twd', 'TWD', 125);
      await put('usd', 'USD', 9);
      expect(await totals([twd]), {('a', 'TWD'): 125});
      expect(await totals([empty, usd, twd, usd]), {
        ('empty', 'TWD'): 0,
        ('a', 'USD'): 9,
        ('a', 'TWD'): 125,
      });
      await put('usd', 'USD', 14);
      expect(await totals([usd, twd]), {('a', 'USD'): 14, ('a', 'TWD'): 125});
    },
  );

  test(
    'ledger scope index survives restart and follows type changes',
    () async {
      final database = await databaseFactoryMemory.openDatabase('ledger-scope');
      addTearDown(database.close);
      final store = LocalDataStore.withDatabase(database);
      Future<void> put(String id, String type) => store.put(
        owner: owner,
        resource: 'accounting_detail',
        id: id,
        data: {'id': id, 'account_id': 'a', 'type': type, 'value': 1},
      );

      await put('one', 'balance');
      expect(
        (await store.ledgerScopeRows(
          owner: owner,
          resource: 'accounting_detail',
          accountId: 'a',
          type: 'balance',
        )).map((row) => row['id']),
        ['one'],
      );

      final restarted = LocalDataStore.withDatabase(database);
      await restarted.put(
        owner: owner,
        resource: 'accounting_detail',
        id: 'one',
        data: {'id': 'one', 'account_id': 'a', 'type': 'other', 'value': 1},
      );
      expect(
        await restarted.ledgerScopeRows(
          owner: owner,
          resource: 'accounting_detail',
          accountId: 'a',
          type: 'balance',
        ),
        isEmpty,
      );
      expect(
        (await restarted.ledgerScopeRows(
          owner: owner,
          resource: 'accounting_detail',
          accountId: 'a',
          type: 'other',
        )).single['id'],
        'one',
      );
    },
  );

  test('calendar range index stays current after writes and deletes', () async {
    final database = await databaseFactoryMemory.openDatabase('calendar-range');
    addTearDown(database.close);
    final store = LocalDataStore.withDatabase(database);
    final start = DateTime(2026, 11, 16);
    final end = start.add(const Duration(days: 7));
    Future<void> put(String id, DateTime date, {bool completed = false}) =>
        store.put(
          owner: owner,
          resource: 'calendar_events',
          id: id,
          data: {
            'id': id,
            'start_date': date.toIso8601String(),
            'end_date': date.add(const Duration(hours: 1)).toIso8601String(),
            'is_completed': completed,
          },
        );

    await put('inside', start.add(const Duration(hours: 2)));
    await put('outside', start.subtract(const Duration(days: 1)));
    expect(
      (await store.calendarRowsInRange(
        owner: owner,
        resource: 'calendar_events',
        start: start,
        end: end,
      )).map((row) => row['id']),
      ['inside'],
    );

    await put('outside', start.add(const Duration(days: 1)));
    await store.delete(owner: owner, resource: 'calendar_events', id: 'inside');
    expect(
      (await store.calendarRowsInRange(
        owner: owner,
        resource: 'calendar_events',
        start: start,
        end: end,
      )).map((row) => row['id']),
      ['outside'],
    );
  });

  test('event history index survives restart and follows mutations', () async {
    final database = await databaseFactoryMemory.openDatabase('event-history');
    addTearDown(database.close);
    final store = LocalDataStore.withDatabase(database);
    final boundary = DateTime(2026, 11, 16);

    Future<void> put(String id, Object? date) => store.put(
      owner: owner,
      resource: 'memory_trace',
      id: id,
      data: {'id': id, 'start_date': date, 'name': id},
    );

    final old = DateTime(2026, 8, 1);
    final latest = boundary.subtract(const Duration(microseconds: 1));
    await put('old', old.toIso8601String());
    await put('latest', latest.toIso8601String());
    await put(
      'next-day',
      boundary.add(const Duration(microseconds: 1)).toIso8601String(),
    );
    await put('equal', boundary.toIso8601String());
    await put('invalid', 'not-a-date');
    windows(LocalDataStore target, {bool older = true}) => target.memoryWindow(
      owner: owner,
      start: boundary,
      end: boundary,
      older: older,
    );
    final first = await windows(store);
    expect(first.rows.map((row) => row['id']), ['latest']);
    expect(first.nextDate, old);
    final current = await windows(store, older: false);
    expect(
      current.rows.map((row) => row['id']),
      unorderedEquals(['equal', 'next-day', 'invalid']),
    );

    final restarted = LocalDataStore.withDatabase(database);
    await put('latest', DateTime(2026, 11, 20).toIso8601String());
    expect((await windows(restarted)).rows.single['id'], 'old');
    await restarted.delete(owner: owner, resource: 'memory_trace', id: 'old');
    final remaining = await windows(restarted);
    expect(remaining.rows, isEmpty);
    expect(remaining.nextDate, isNull);
  });

  test(
    'event range index keeps undated rows and excludes other dates',
    () async {
      final database = await databaseFactoryMemory.openDatabase('event-range');
      addTearDown(database.close);
      final store = LocalDataStore.withDatabase(database);
      Future<void> put(String id, Object? date) => store.put(
        owner: owner,
        resource: 'memory_trace',
        id: id,
        data: {'id': id, 'start_date': date, 'name': id},
      );
      await put('before', '2026-10-31T23:59:59');
      await put('exact-start', '2026-11-01T00:00:00');
      await put('fraction-start', '2026-11-01T00:00:00.000001');
      await put('inside', '2026-11-15T20:00:00');
      await put('last-fraction', '2026-11-30T23:59:59.999999');
      await put('after', '2026-12-01T00:00:00');
      await put('missing', null);
      await put('invalid', 'invalid');

      Future<List<String>> ids() async => (await store.eventRowsInRange(
        owner: owner,
        resource: 'memory_trace',
        start: DateTime(2026, 11),
        end: DateTime(2026, 11, 30),
      )).map((row) => row['id'] as String).toList();

      expect(
        await ids(),
        unorderedEquals([
          'exact-start',
          'fraction-start',
          'inside',
          'last-fraction',
          'missing',
          'invalid',
        ]),
      );
      await put('inside', '2027-01-01');
      expect(await ids(), isNot(contains('inside')));
    },
  );

  test('first matching row avoids loading unrelated local records', () async {
    final database = await databaseFactoryMemory.openDatabase('first-match');
    addTearDown(database.close);
    final store = LocalDataStore.withDatabase(database);
    await store.put(
      owner: owner,
      resource: 'accounting_account',
      id: 'one',
      data: {'id': 'one', 'name': 'First'},
    );
    await store.put(
      owner: 'other@example.com',
      resource: 'accounting_account',
      id: 'other',
      data: {'id': 'other', 'name': 'Target'},
    );
    await store.put(
      owner: owner,
      resource: 'accounting_account',
      id: 'two',
      data: {'id': 'two', 'name': 'Target'},
    );

    final result = await store.readOnlyFirstMatchingRow(
      owner: owner,
      resource: 'accounting_account',
      matches: (row) => row['name'] == 'Target',
    );
    expect(result?['id'], 'two');
    expect(() => result!['name'] = 'changed', throwsUnsupportedError);
  });

  test('default account pointer repairs itself after deletion', () async {
    final database = await databaseFactoryMemory.openDatabase(
      'default-account',
    );
    addTearDown(database.close);
    final store = LocalDataStore.withDatabase(database);
    Future<void> put(String id, bool valid) => store.put(
      owner: owner,
      resource: 'point_record_account',
      id: id,
      data: {'id': id, 'is_valid': valid, 'points': 0},
    );

    await put('invalid', false);
    await put('first', true);
    expect(
      (await store.defaultAccount(
        owner: owner,
        resource: 'point_record_account',
      ))?['id'],
      'first',
    );
    await put('second', true);
    await store.delete(
      owner: owner,
      resource: 'point_record_account',
      id: 'first',
    );
    expect(
      (await LocalDataStore.withDatabase(
        database,
      ).defaultAccount(owner: owner, resource: 'point_record_account'))?['id'],
      'second',
    );
  });
}
