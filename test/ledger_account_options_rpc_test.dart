import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/repository_ledger_account_options.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test(
    'device account picker only pins active accounts owned by the viewer',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'account-options',
      );
      addTearDown(db.close);
      final store = LocalDataStore.withDatabase(db);
      const owner = 'owner@example.test';
      const resource = 'accounting_account';
      for (final (id, name, active, account) in [
        ('a', 'Alpha', true, owner),
        ('z', 'Zulu', true, owner),
        ('disabled', 'Inactive', false, owner),
        ('other', 'Other', true, 'other@example.test'),
      ]) {
        await store.put(
          owner: account,
          resource: resource,
          id: id,
          data: {
            'id': id,
            'account': name,
            'is_valid': active,
            'category': 'personal',
          },
        );
      }
      Future<List<String>> visible(String selectedId) async =>
          (await RepositoryLedgerAccountOptions.readLocalPage(
            store: store,
            resource: resource,
            owner: owner,
            search: '',
            cursor: null,
            selectedId: selectedId,
            limit: 1,
          )).rows.map((row) => row.id).toList();
      expect(await visible('z'), ['z', 'a']);
      expect(await visible('disabled'), ['a']);
      expect(await visible('other'), ['a']);
      expect(await visible('deleted'), ['a']);
      final first = await RepositoryLedgerAccountOptions.readLocalPage(
        store: store,
        resource: resource,
        owner: owner,
        search: '',
        cursor: null,
        selectedId: null,
        limit: 1,
      );
      final cached = await RepositoryLedgerAccountOptions.readLocalPage(
        store: store,
        resource: resource,
        owner: owner,
        search: '',
        cursor: null,
        selectedId: null,
        limit: 1,
      );
      expect(cached.rows.single, same(first.rows.single));
      final page = await RepositoryLedgerAccountOptions.readLocalPage(
        store: store,
        resource: resource,
        owner: owner,
        search: '',
        cursor: first.nextCursor,
        selectedId: null,
        limit: 1,
      );
      expect(page.rows.single.id, 'z');
      await store.put(
        owner: owner,
        resource: resource,
        id: 'a',
        data: {
          'id': 'a',
          'account': 'Alpha',
          'is_valid': false,
          'category': 'personal',
        },
      );
      expect(await visible('a'), ['z']);
      store.clearLedgerAccountOptionReads(owner);
      final afterClear = await RepositoryLedgerAccountOptions.readLocalPage(
        store: store,
        resource: resource,
        owner: owner,
        search: '',
        cursor: null,
        selectedId: null,
        limit: 1,
      );
      expect(afterClear.rows.single, isNot(same(page.rows.single)));
    },
  );
  test('dashboard account selectors use lightweight option services', () {
    final accounting = File(
      'lib/accounting/service_accounting.dart',
    ).readAsStringSync();
    final points = File(
      'lib/point_record/service_point_record.dart',
    ).readAsStringSync();

    final accountSelector = File(
      'lib/pages/home/widgets/dashboard/account_selector_button.dart',
    ).readAsStringSync();
    final pointSelector = File(
      'lib/pages/home/widgets/dashboard/point_selector_button.dart',
    ).readAsStringSync();

    expect(accountSelector, contains('.fetchAccountOptionPage('));
    expect(pointSelector, contains('.fetchAccountOptionPage('));
    for (final source in [accounting, points]) {
      expect(source, isNot(contains('int? projectLimit')));
      expect(source, isNot(contains("'get_my_ledger_account_options'")));
      expect(source, contains('fetchAccountOptionPage'));
    }
  });

  test('combined owned/shared account picker uses search and cursor', () {
    final sql = File(
      'supabase/migrations/20261118000600_dashboard_ledger_picker.sql',
    ).readAsStringSync();

    expect(sql, contains("p_kind not in ('accounting', 'points')"));
    expect(sql, contains('auth.uid() is null'));
    expect(sql, contains('p_cursor jsonb'));
    expect(sql, contains('p_search text'));
    expect(sql, contains('p_selected_id text'));
    expect(sql, contains('public.ledger_read_shares'));
    expect(sql, contains("'shared_kind', s.kind"));
    expect(sql, contains('(f.sort_group, f.sort_name, f.sort_id)'));
    expect(
      sql,
      contains('drop function if exists public.get_my_ledger_account_options'),
    );
    expect(sql, contains('to authenticated, service_role'));
    expect(sql, contains("notify pgrst, 'reload schema'"));
    expect(sql, isNot(contains("'balance',")));
    expect(sql, isNot(contains("'points',")));
    expect(sql, isNot(contains("'main_currency',")));
    expect(sql, isNot(contains("'exchange_rate',")));
  });
}
