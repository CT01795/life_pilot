import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/repository_local_record_history.dart';
import 'package:life_pilot/record_statistics/repository_ledger_explorer.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';

class _Store extends LocalDataStore {
  _Store(super.database) : super.withDatabase();
  bool fail = false;
  @override
  Future<List<Map<String, dynamic>>> list({
    required String owner,
    required String resource,
  }) => throw StateError('History must not copy the complete resource');
  @override
  Future<List<Map<String, dynamic>>> readOnlyRows({
    required String owner,
    required String resource,
  }) => throw StateError('History must not read the complete resource');

  @override
  Future<List<Map<String, dynamic>>> readOnlyMatchingRows({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    Object? cacheScope,
  }) {
    if (fail) throw StateError('read unavailable');
    return super.readOnlyMatchingRows(
      owner: owner,
      resource: resource,
      matches: matches,
      cacheScope: cacheScope,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> ledgerScopeRows({
    required String owner,
    required String resource,
    required String accountId,
    required String type,
  }) {
    if (fail) throw StateError('read unavailable');
    return super.ledgerScopeRows(
      owner: owner,
      resource: resource,
      accountId: accountId,
      type: type,
    );
  }
}

void main() {
  var sequence = 0;
  for (final resource in ['accounting_detail', 'point_record_detail']) {
    group(resource, () {
      late Database db;
      late _Store store;
      late RepositoryLocalRecordHistory repository;
      const owner = 'one@example.com';
      final type = resource == 'accounting_detail' ? 'balance' : 'points';
      Future<void> put(
        String id,
        String? date, {
        String user = owner,
        String account = 'a',
        String? rowType,
        String category = 'uncategorized',
        int value = 1,
      }) => store.put(
        owner: user,
        resource: resource,
        id: id,
        data: {
          'id': id,
          'account_id': account,
          'date': date,
          'type': rowType ?? type,
          'primary_category': category,
          'value': value,
        },
      );
      Future<LedgerExplorerPage<Map<String, dynamic>>> page() async =>
          RepositoryLedgerExplorer.localPage(
            await repository.accountRows(
              owner: owner,
              resource: resource,
              accountId: 'a',
              type: type,
            ),
            filter: const LedgerExplorerFilter(),
            offset: 0,
          );
      Future<Map<String, dynamic>?> latestDetail() =>
          repository.latestEntryDefaults(
            owner: owner,
            resource: resource,
            accountId: 'a',
            type: type,
          );

      test('ledger batch commits together and rejects stale storage', () async {
        await store.setPreferredLocation(owner, DataStorageLocation.local);
        Map<String, Object?> row(String id) => {
          'id': id,
          'account_id': 'a',
          'type': type,
          'value': 3,
        };
        Future<void> submit(List<String> ids) => store.insertLedgerDetails(
          owner: owner,
          resource: resource,
          rows: ids.map(row).toList(),
          assertCurrent: () {},
        );

        await submit(['first', 'second']);
        expect((await page()).rows, hasLength(2));
        expect((await page()).accountTotal, 6);
        await expectLater(submit(['will-rollback', 'first']), throwsStateError);
        expect((await page()).rows, hasLength(2));
        expect((await page()).accountTotal, 6);
        await store.setPreferredLocation(owner, DataStorageLocation.cloud);
        await expectLater(submit(['stale']), throwsStateError);
        expect((await page()).rows, hasLength(2));
      });

      setUp(() async {
        db = await databaseFactoryMemory.openDatabase('history-${sequence++}');
        store = _Store(db);
        repository = RepositoryLocalRecordHistory(store: store);
      });
      tearDown(() => db.close());
      test(
        'page totals include older rows and refresh after a write',
        () async {
          Future<num?> total() async => (await page()).accountTotal;
          await put('old', '2026-01-01', value: 10);
          await put('new', '2026-09-01', value: 5);
          await put('other', '2026-09-01', account: 'b', value: 100);
          expect(await total(), 15);
          expect(await total(), 15);
          await put('new', '2026-09-01', value: 8);
          expect(await total(), 18);
        },
      );
      test('empty resource returns no history', () async {
        expect((await page()).rows, isEmpty);
        expect(await latestDetail(), isNull);
      });
      test(
        'latest defaults skip reserved records but paging and totals retain them',
        () async {
          await put('old', '2026-01-01');
          await put('reserved', '2026-11-01', category: 'reserved');
          await put('other', '2026-12-01', account: 'b');
          expect((await latestDetail())?['id'], 'old');
          expect((await page()).rows.map((row) => row['id']), [
            'reserved',
            'old',
          ]);
          expect((await page()).accountTotal, 2);
        },
      );
      test(
        'latest defaults return null for nonmatching account or type',
        () async {
          await put('other', '2026-10-01', rowType: 'other');
          expect(await latestDetail(), isNull);
          await put('match', '2026-09-01', rowType: type.toUpperCase());
          expect((await latestDetail())?['id'], 'match');
        },
      );
      test(
        'latest default row is read-only and fresh after mutation',
        () async {
          await put('one', '2026-09-01');
          final previous = await latestDetail();
          expect(() => previous!['date'] = 'changed', throwsUnsupportedError);
          await put('two', '2026-10-01');
          expect((await latestDetail())?['id'], 'two');
          expect(previous?['id'], 'one');
        },
      );
      test('scope ignores other owners, accounts, and entry types', () async {
        await put('wrong-owner', '2026-10-01', user: 'other@example.com');
        await put('wrong-account', '2026-10-01', account: 'b');
        await put('wrong-type', '2026-10-01', rowType: 'other');
        await put('match', '2026-09-01', rowType: type.toUpperCase());
        expect((await page()).rows.map((row) => row['id']), ['match']);
        await store.delete(owner: owner, resource: resource, id: 'match');
        expect((await page()).rows, isEmpty);
      });
      test(
        'read failures propagate instead of becoming empty history',
        () async {
          store.fail = true;
          await expectLater(page(), throwsStateError);
          await expectLater(latestDetail(), throwsStateError);
        },
      );
    });
  }
}
