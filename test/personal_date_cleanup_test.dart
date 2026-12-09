import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/model_subscription_usage.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  test('cloud-only usage is not an overage of local personal storage', () {
    const rows = [
      SubscriptionUsage(resource: 'recommended_events', used: 3, quota: 0),
      SubscriptionUsage(resource: 'recommended_attractions', used: 1, quota: 0),
      SubscriptionUsage(resource: 'calendar_shares', used: 5, quota: 0),
      SubscriptionUsage(resource: 'image_bytes', used: 10, quota: 0),
      SubscriptionUsage(resource: 'accounting_detail', used: 30, quota: -1),
      SubscriptionUsage(resource: 'memory_trace', used: 2, quota: 1),
    ];
    expect(personalStorageOverages(rows, storesLocally: true), [rows.last]);
    expect(personalStorageOverages(rows, storesLocally: false), hasLength(5));
    expect(rows.first.quota, 0);
  });
  const owner = 'owner@example.test';
  late Database database;
  late LocalDataStore store;
  setUp(() async {
    database = await newDatabaseFactoryMemory().openDatabase('cleanup.db');
    store = LocalDataStore.withDatabase(database);
  });
  tearDown(() => database.close());

  Future<void> add(
    String resource,
    String id,
    Map<String, Object?> data, {
    String account = owner,
  }) => store.put(
    owner: account,
    resource: resource,
    id: id,
    data: {'id': id, ...data},
  );

  Future<PersonalDateCleanupPreview> cleanup(
    DateTime cutoff, [
    String? token,
    Set<PersonalCleanupModule>? modules,
  ]) => store.cleanupPersonalBefore(
    owner: owner,
    cutoff: cutoff,
    modules: modules ?? PersonalCleanupModule.values.toSet(),
    ensureCurrent: () {},
    confirmedToken: token,
  );

  test('preview and deletion are restricted to the selected modules', () async {
    await add(TableNames.calendarEvents, 'calendar', {
      'start_date': '2025-10-01',
    });
    await add(TableNames.memoryTrace, 'memory', {'start_date': '2025-10-01'});
    await add(TableNames.gameUser, 'game', {'created_at': '2025-10-01'});
    final cutoff = DateTime(2025, 11, 1);
    const memories = {PersonalCleanupModule.memories};
    const calendar = {PersonalCleanupModule.calendar};
    const otherModules = {
      PersonalCleanupModule.calendar,
      PersonalCleanupModule.games,
    };
    final preview = await cleanup(cutoff, null, memories);
    expect(preview.reclaimed, 1);
    expect(preview.monthly, 0);
    await expectLater(
      cleanup(cutoff, preview.token, calendar),
      throwsStateError,
    );
    expect((await cleanup(cutoff, null, otherModules)).reclaimed, 2);
    await cleanup(cutoff, preview.token, memories);
    expect((await cleanup(cutoff, null, memories)).hasChanges, isFalse);
    expect((await cleanup(cutoff, null, otherModules)).reclaimed, 2);
  });

  test(
    'calendar end, game history, and monthly ledger totals are scoped',
    () async {
      await add(TableNames.calendarEvents, 'old', {'start_date': '2025-10-01'});
      await add(TableNames.calendarEvents, 'overlap', {
        'start_date': '2025-10-01',
        'end_date': '2025-11-03',
      });
      await add(TableNames.memoryTrace, 'memory', {'start_date': '2025-10-03'});
      await add(TableNames.calendarEvents, 'other', {
        'start_date': '2025-10-03',
      }, account: 'other@example.test');
      await add(TableNames.gameUser, 'game', {'created_at': '2025-10-01'});
      await add(TableNames.gameTranslationUser, 'answer', {
        'created_at': '2025-10-04',
      });
      await add('game_translation', 'question', {'created_at': '2025-10-04'});
      for (final (id, date, value, currency) in [
        ('1', '2025-10-07', 40, 'TWD'),
        ('2', '2025-10-14', -10, 'TWD'),
        ('3', '2025-10-20', 15, 'USD'),
        ('4', '2025-11-01', 80, 'TWD'),
      ]) {
        await add(TableNames.accountingDetail, id, {
          'account_id': 'wallet',
          'type': 'balance',
          'date': date,
          'value': value,
          'currency': currency,
        });
      }
      for (final (id, date, value) in [
        ('a', '2025-10-03', 7),
        ('b', '2025-10-09', -2),
        ('c', '2025-11-01', 13),
      ]) {
        await add(TableNames.pointRecordDetail, id, {
          'account_id': 'points',
          'type': 'points',
          'date': date,
          'value': value,
        });
      }
      final date = DateTime(2025, 11, 1);
      final preview = await cleanup(date);
      expect(preview.reclaimed, 6);
      expect(preview.monthly, 3);
      expect(
        await store.readOnlyRow(
          owner: owner,
          resource: TableNames.memoryTrace,
          id: 'memory',
        ),
        isNotNull,
      );
      store.setCreateAllowed(owner, false);
      final result = await cleanup(date, preview.token);
      expect(result.calendarIds, ['old']);
      expect(
        await store.readOnlyRows(
          owner: owner,
          resource: TableNames.gameTranslationUser,
        ),
        isEmpty,
      );
      expect(
        await store.readOnlyRows(owner: owner, resource: 'game_translation'),
        hasLength(1),
      );
      expect(
        await store.readOnlyRows(
          owner: owner,
          resource: TableNames.calendarEvents,
        ),
        hasLength(1),
      );
      expect(
        await store.readOnlyRows(
          owner: 'other@example.test',
          resource: TableNames.calendarEvents,
        ),
        hasLength(1),
      );
      final accounting = await store.readOnlyRows(
        owner: owner,
        resource: TableNames.accountingDetail,
      );
      expect(
        accounting.map((row) => row['value']),
        unorderedEquals([30, 15, 80]),
      );
      expect(
        accounting.where(
          (row) => row['group'] == PersonalDateCleanupPlan.archiveGroup,
        ),
        hasLength(2),
      );
      final points = await store.readOnlyRows(
        owner: owner,
        resource: TableNames.pointRecordDetail,
      );
      expect(points.map((row) => row['value']), unorderedEquals([5, 13]));
      expect((await cleanup(date)).hasChanges, isFalse);
      store.setCreateAllowed(owner, true);
      await add(TableNames.accountingDetail, 'late', {
        'account_id': 'wallet',
        'type': 'balance',
        'date': '2025-10-30',
        'value': 3,
        'currency': 'TWD',
      });
      final second = await cleanup(date);
      await cleanup(date, second.token);
      expect(
        (await store.readOnlyRows(
          owner: owner,
          resource: TableNames.accountingDetail,
        )).map((row) => row['value']),
        unorderedEquals([33, 15, 80]),
      );
    },
  );

  test(
    'changed data invalidates a confirmed preview before deleting',
    () async {
      await add(TableNames.memoryTrace, 'first', {'start_date': '2025-01-01'});
      final date = DateTime(2025, 2, 1);
      final initial = await cleanup(date);
      await add(TableNames.memoryTrace, 'second', {'start_date': '2025-01-10'});
      await expectLater(cleanup(date, initial.token), throwsStateError);
      expect(
        await store.readOnlyRows(
          owner: owner,
          resource: TableNames.memoryTrace,
        ),
        hasLength(2),
      );
    },
  );
}
