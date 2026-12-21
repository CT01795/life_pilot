import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/model_local_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_record_statistics.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/value_parser.dart';

class _CountedDate implements DateTime {
  final DateTime value;
  int reads = 0;
  _CountedDate(this.value);
  @override
  DateTime toLocal() => this;
  @override
  int get year {
    reads++;
    return value.year;
  }

  @override
  int get month {
    reads++;
    return value.month;
  }

  @override
  bool isBefore(DateTime other) {
    reads++;
    return value.isBefore(other);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountedRow extends MapBase<String, dynamic> {
  final Map<String, dynamic> data;
  int reads = 0;
  _CountedRow(Map<String, dynamic> data) : data = Map.unmodifiable(data);
  @override
  dynamic operator [](Object? key) {
    reads++;
    return data[key];
  }

  @override
  Iterable<String> get keys => data.keys;
  @override
  void operator []=(String key, dynamic value) =>
      throw UnsupportedError('read-only');
  @override
  void clear() => throw UnsupportedError('read-only');
  @override
  dynamic remove(Object? key) => throw UnsupportedError('read-only');
}

class _SnapshotStore extends LocalDataStore {
  List<Map<String, dynamic>> snapshot = const [];
  Completer<void>? gate;
  int reads = 0;
  final _indexed =
      <
        (String, String, String, String?),
        (
          Object,
          ({num total, List<Map<String, dynamic>> rows, Object revision}),
        )
      >{};
  _SnapshotStore(super.database) : super.withDatabase();

  @override
  Future<Map<String, dynamic>?> readOnlyRow({
    required String owner,
    required String resource,
    required String id,
  }) async => {'id': id, 'is_valid': true};
  @override
  Future<List<Map<String, dynamic>>> readOnlyRows({
    required String owner,
    required String resource,
  }) async {
    reads++;
    await gate?.future;
    return snapshot;
  }

  @override
  Future<({num total, List<Map<String, dynamic>> rows, Object revision})>
  ledgerStatistics({
    required String owner,
    required String resource,
    required String accountId,
    String? currency,
    required DateTime now,
    required bool history,
    bool Function()? shouldContinue,
  }) async {
    reads++;
    await gate?.future;
    if (shouldContinue?.call() == false) {
      return (
        total: 0 as num,
        rows: const <Map<String, dynamic>>[],
        revision: Object(),
      );
    }
    final key = (owner, resource, accountId, currency);
    final cached = _indexed[key];
    if (cached != null && identical(cached.$1, snapshot)) return cached.$2;
    final selected = snapshot.where(
      (row) =>
          row['account_id'] == accountId &&
          (resource != TableNames.accountingDetail ||
              currency == null ||
              row['currency'] == currency),
    );
    final result = (
      total: selected.fold<num>(
        0,
        (sum, row) => sum + parseNumValue(row['value']),
      ),
      rows: List<Map<String, dynamic>>.unmodifiable(selected),
      revision: snapshot as Object,
    );
    _indexed[key] = (snapshot, result);
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 20);
  Map<String, dynamic> row(
    String id,
    num value, {
    String account = 'a',
    String currency = 'TWD',
    String date = '2026-10-20',
  }) => {
    'id': id,
    'account_id': account,
    'currency': currency,
    'date': date,
    'value': value,
  };
  test(
    'model retains total, month, history, account and currency semantics',
    () {
      final model = ModelLocalRecordStatistics(
        [
          row('current', 10),
          row('old', 100, date: '2020-01-01'),
          row('future', 20, date: '2026-11-01'),
          row('invalid', 3, date: 'invalid'),
          row('other', 900, account: 'b'),
          row('usd', 800, currency: 'USD'),
        ],
        accountId: 'a',
        kind: RecordStatisticsKind.accounting,
        currency: 'TWD',
      );
      expect(
        model.total,
        133,
      ); // Invalid dates remain included in the original total semantics.
      expect(model.rows(now: now).map((row) => row['id']), ['current']);
      expect(model.rows(now: now, history: true).map((row) => row['id']), [
        'current',
        'old',
        'future',
      ]);
      expect(model.rows(now: DateTime(2026, 11)).map((row) => row['id']), [
        'future',
      ]);
    },
  );
  test(
    'points ignore currency and output list mutations cannot modify the projection',
    () {
      final model = ModelLocalRecordStatistics(
        [row('a', -2), row('b', 5, currency: 'USD')],
        accountId: 'a',
        kind: RecordStatisticsKind.points,
        currency: 'TWD',
      );
      expect(model.total, 3);
      model.rows(now: now).clear();
      expect(model.rows(now: now), hasLength(2));
    },
  );

  for (final kind in RecordStatisticsKind.values) {
    test(
      '$kind month buckets match legacy filtering across randomized data',
      () {
        final random = Random(43);
        for (var batch = 0; batch < 80; batch++) {
          final source = List<Map<String, dynamic>>.generate(
            150,
            (index) => {
              'id': '$index',
              'account_id': index % 7 == 0 ? 'b' : 'a',
              'currency': index % 4 == 0 ? 'USD' : 'TWD',
              'date': index % 17 == 0
                  ? 'invalid'
                  : DateTime(
                      2025,
                      1 + random.nextInt(36),
                      1 + random.nextInt(28),
                    ).toUtc().toIso8601String(),
              'value': index % 9 == 0 ? '2.3456' : random.nextInt(2000) - 1000,
            },
          );
          for (final currency in <String?>['TWD', null]) {
            final matching = source
                .where(
                  (row) =>
                      row['account_id'] == 'a' &&
                      (kind == RecordStatisticsKind.points ||
                          currency == null ||
                          row['currency'] == currency),
                )
                .toList();
            final model = ModelLocalRecordStatistics(
              source,
              accountId: 'a',
              kind: kind,
              currency: currency,
            );
            expect(
              model.total,
              matching.fold<num>(
                0,
                (sum, row) => sum + parseNumValue(row['value']),
              ),
            );
            expect(
              model.rows(now: now, history: true),
              matching.where(
                (row) =>
                    tryParseDateTimeValue(row['date'], toLocal: true) != null,
              ),
            );
            for (final month in [
              DateTime(2025),
              DateTime(2026, 10),
              DateTime(2027, 12),
            ]) {
              final end = DateTime(month.year, month.month + 1);
              final expected = matching.where((row) {
                final date = tryParseDateTimeValue(row['date'], toLocal: true);
                return date != null &&
                    !date.isBefore(month) &&
                    date.isBefore(end);
              });
              expect(model.rows(now: month), expected);
            }
          }
        }
      },
    );
  }

  test('repeated month lookups never revisit parsed historical dates', () {
    final dates = List.generate(
      2400,
      (index) => _CountedDate(DateTime(2000 + index ~/ 12, index % 12 + 1)),
    );
    final source = List<Map<String, dynamic>>.generate(
      dates.length,
      (index) => {
        'account_id': 'a',
        'currency': 'TWD',
        'value': 1,
        'date': dates[index],
      },
    );
    final model = ModelLocalRecordStatistics(
      source,
      accountId: 'a',
      kind: RecordStatisticsKind.accounting,
      currency: 'TWD',
    );
    final reads = dates.fold<int>(0, (sum, date) => sum + date.reads);
    for (var index = 0; index < 100; index++) {
      expect(model.rows(now: DateTime(2026, 10)), hasLength(1));
      expect(model.rows(now: DateTime(3000)), isEmpty);
    }
    expect(dates.fold<int>(0, (sum, date) => sum + date.reads), reads);
  });

  test('month boundaries use parsed local dates and preserve input order', () {
    final first = DateTime(2026, 10);
    final source = <Map<String, dynamic>>[
      {
        'id': 'end',
        'account_id': 'a',
        'date': DateTime(
          2026,
          11,
        ).subtract(const Duration(microseconds: 1)).toUtc(),
        'value': -2,
      },
      {
        'id': 'before',
        'account_id': 'a',
        'date': first.subtract(const Duration(microseconds: 1)).toUtc(),
        'value': 3,
      },
      {
        'id': 'first',
        'account_id': 'a',
        'date': first.toUtc().toIso8601String(),
        'value': 4,
      },
      {
        'id': 'next',
        'account_id': 'a',
        'date': DateTime(2026, 11).toUtc(),
        'value': 5,
      },
    ];
    final model = ModelLocalRecordStatistics(
      source,
      accountId: 'a',
      kind: RecordStatisticsKind.points,
    );
    expect(model.rows(now: now).map((row) => row['id']), ['end', 'first']);
    expect(identical(model.rows(now: now).first, source.first), true);
  });

  test(
    'mutating returned month and history lists cannot alter bucket contents',
    () {
      final source = List<Map<String, dynamic>>.unmodifiable([
        row('a', 1),
        row('b', 2, date: '2025-12-01'),
      ]);
      final model = ModelLocalRecordStatistics(
        source,
        accountId: 'a',
        kind: RecordStatisticsKind.points,
      );
      model.rows(now: now).add(row('injected', 99));
      model.rows(now: now, history: true).clear();
      expect(model.rows(now: now).map((row) => row['id']), ['a']);
      expect(model.rows(now: now, history: true).map((row) => row['id']), [
        'a',
        'b',
      ]);
      expect(model.total, 3);
      expect(source.length, 2);
    },
  );

  test('empty buckets and empty sources return independent mutable lists', () {
    final model = ModelLocalRecordStatistics(
      [],
      accountId: 'a',
      kind: RecordStatisticsKind.points,
    );
    model.rows(now: now).add(row('new', 1));
    expect(model.rows(now: now), isEmpty);
    expect(model.rows(now: now, history: true), isEmpty);
    expect(model.total, 0);
  });
  group('service snapshot reuse and invalidation', () {
    late Database db;
    late _SnapshotStore store;
    late ServiceRecordStatistics service;
    setUp(() async {
      db = await databaseFactoryMemory.openDatabase('projection');
      store = _SnapshotStore(db);
      service = ServiceRecordStatistics(localStore: store);
    });
    tearDown(() => db.close());
    Future<num> total({
      String owner = 'one@example.com',
      String account = 'a',
      String? currency = 'TWD',
      RecordStatisticsKind kind = RecordStatisticsKind.accounting,
    }) => service.readTotal(
      owner: owner,
      storage: DataStorageLocation.local,
      accountId: account,
      kind: kind,
      currency: currency,
    );
    Future<List<Map<String, dynamic>>> records() => service.read(
      owner: 'one@example.com',
      storage: DataStorageLocation.local,
      accountId: 'a',
      kind: RecordStatisticsKind.accounting,
      currency: 'TWD',
      now: now,
    );
    test(
      'alternating accounts reuse their unchanged local projections',
      () async {
        final source = _CountedRow(row('a', 10));
        store.snapshot = List.unmodifiable([
          source,
          row('b', 20, account: 'b'),
        ]);
        expect(await total(), 10);
        expect(await total(account: 'b'), 20);
        final reads = source.reads;
        for (var i = 0; i < 20; i++) {
          expect(await total(), 10);
          expect(await total(account: 'b'), 20);
        }
        expect(source.reads, reads);
      },
    );

    test(
      'bounded cache evicts least recently used account, not recent hits',
      () async {
        final source = _CountedRow(row('a', 10));
        store.snapshot = List.unmodifiable([source]);
        expect(await total(), 10);
        for (var i = 0; i < 7; i++) {
          expect(await total(account: 'other-$i'), 0);
        }
        // Touch a so other-0 becomes the eviction candidate.
        expect(await total(), 10);
        expect(await total(account: 'ninth'), 0);
        final reads = source.reads;
        expect(await total(), 10);
        expect(await total(account: 'other-1'), 0);
        expect(source.reads, reads);
        expect(await total(account: 'other-0'), 0);
        // The service projection was evicted, but the persistent aggregate
        // remains reusable without revisiting raw detail rows.
        expect(source.reads, reads);
      },
    );

    test('replacement invalidates every cached account projection', () async {
      store.snapshot = List.unmodifiable([
        row('a', 10),
        row('b', 20, account: 'b'),
      ]);
      expect(await total(), 10);
      expect(await total(account: 'b'), 20);
      store.snapshot = List.unmodifiable([
        row('a', -5),
        row('b', 7, account: 'b'),
      ]);
      expect(await total(account: 'b'), 7);
      expect(await total(), -5);
    });

    test('owner changes discard all previous owner projections', () async {
      final source = _CountedRow(row('a', 10));
      store.snapshot = List.unmodifiable([source]);
      expect(await total(), 10);
      expect(await total(account: 'b'), 0);
      expect(await total(owner: 'two@example.com'), 10);
      final reads = source.reads;
      expect(await total(), 10);
      expect(source.reads, reads);
    });
    for (final kind in RecordStatisticsKind.values) {
      test(
        '$kind: cancellation during local IO skips projection work',
        () async {
          final source = _CountedRow(row('a', 12));
          store.snapshot = List.unmodifiable([source]);
          store.gate = Completer<void>();
          var active = true;
          final pending = service.read(
            owner: 'one@example.com',
            storage: DataStorageLocation.local,
            accountId: 'a',
            kind: kind,
            currency: 'TWD',
            now: now,
            shouldContinue: () => active,
          );
          active = false;
          store.gate!.complete();
          expect(await pending, isEmpty);
          expect(source.reads, 0);
          store.gate = null;
          expect(await total(kind: kind), 12);
          expect(source.reads, greaterThan(0));
        },
      );
      test(
        '$kind: cancelled replacement cannot corrupt the previous cache',
        () async {
          final old = _CountedRow(row('a', 10));
          final previous = List<Map<String, dynamic>>.unmodifiable([old]);
          store.snapshot = previous;
          expect(await total(kind: kind), 10);
          final previousReads = old.reads;
          final replacement = _CountedRow(row('a', 20));
          store.snapshot = List.unmodifiable([replacement]);
          store.gate = Completer<void>();
          var active = true;
          final pending = service.read(
            owner: 'one@example.com',
            storage: DataStorageLocation.local,
            accountId: 'a',
            kind: kind,
            currency: 'TWD',
            now: now,
            shouldContinue: () => active,
          );
          active = false;
          store.gate!.complete();
          expect(await pending, isEmpty);
          expect(replacement.reads, 0);
          store.gate = null;
          store.snapshot = previous;
          expect(await total(kind: kind), 10);
          expect(old.reads, previousReads);
          store.snapshot = List.unmodifiable([replacement]);
          expect(await total(kind: kind), 20);
        },
      );
    }
    test('already cancelled local reads perform no database request', () async {
      expect(
        await service.read(
          owner: 'one@example.com',
          storage: DataStorageLocation.local,
          accountId: 'a',
          kind: RecordStatisticsKind.accounting,
          now: now,
          shouldContinue: () => false,
        ),
        isEmpty,
      );
      expect(store.reads, 0);
    });
    test(
      'parallel total and monthly read scan the same immutable snapshot only once',
      () async {
        final source = _CountedRow(row('a', 12.3456));
        store.snapshot = List.unmodifiable([source]);
        final first = await total();
        final reads = source.reads;
        expect(first, 12.3456);
        expect(await records(), hasLength(1));
        final queries = store.reads;
        await Future.wait([total(), records(), total()]);
        expect(store.reads - queries, 1);
        expect(source.reads, reads);
      },
    );
    test(
      'replacing a snapshot recalculates even when ID and list length are unchanged',
      () async {
        store.snapshot = List.unmodifiable([row('a', 10)]);
        expect(await total(), 10);
        store.snapshot = List.unmodifiable([row('a', 20)]);
        expect(await total(), 20);
        store.snapshot = const [];
        expect(await total(), 0);
        expect(await records(), isEmpty);
      },
    );
    test(
      'a cancelled view does not cancel another consumer of the shared read',
      () async {
        store.snapshot = List.unmodifiable([row('a', 7)]);
        final gate = store.gate = Completer<void>();
        var active = true;
        final changingScope = service.read(
          owner: 'one@example.com',
          storage: DataStorageLocation.local,
          accountId: 'a',
          kind: RecordStatisticsKind.accounting,
          currency: 'TWD',
          now: now,
          shouldContinue: () => active,
        );
        final remaining = total();
        await Future<void>.delayed(Duration.zero);
        expect(store.reads, 1);
        active = false;
        gate.complete();
        expect(await changingScope, isEmpty);
        expect(await remaining, 7);
        expect(store.reads, 1);
      },
    );
    test(
      'same list identity never reuses another account, currency, owner or resource scope',
      () async {
        final source = _CountedRow(row('a', 5));
        store.snapshot = List.unmodifiable([
          source,
          row('b', 99, account: 'b'),
          row('usd', 7, currency: 'USD'),
        ]);
        expect(await total(), 5);
        expect(await total(account: 'b'), 99);
        expect(await total(currency: 'USD'), 7);
        expect(await total(kind: RecordStatisticsKind.points), 12);
        final reads = source.reads;
        expect(
          await total(
            owner: 'two@example.com',
            kind: RecordStatisticsKind.points,
          ),
          12,
        );
        expect(source.reads, greaterThan(reads));
      },
    );
  });
  test(
    'actual local writes and deletion replace cached snapshots and refresh totals',
    () async {
      final db = await databaseFactoryMemory.openDatabase('real-projection');
      addTearDown(db.close);
      final store = LocalDataStore.withDatabase(db);
      final service = ServiceRecordStatistics(localStore: store);
      await store.put(
        owner: 'one@example.com',
        resource: TableNames.accountingAccount,
        id: 'a',
        data: {'id': 'a', 'account': 'Test account', 'is_valid': true},
      );
      Future<num> total() => service.readTotal(
        owner: 'one@example.com',
        storage: DataStorageLocation.local,
        accountId: 'a',
        kind: RecordStatisticsKind.accounting,
        currency: 'TWD',
      );
      Future<void> put(num value) => store.put(
        owner: 'one@example.com',
        resource: TableNames.accountingDetail,
        id: 'a',
        data: row('a', value),
      );
      await put(10);
      expect(await total(), 10);
      await put(20);
      expect(await total(), 20);
      await store.delete(
        owner: 'one@example.com',
        resource: TableNames.accountingDetail,
        id: 'a',
      );
      expect(await total(), 0);
    },
  );
}
