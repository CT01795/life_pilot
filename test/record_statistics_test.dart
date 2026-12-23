import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/record_statistics/controller_record_statistics.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_record_statistics.dart';
import 'package:life_pilot/record_statistics/repository_local_statistics_account.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:sembast/sembast_memory.dart';

class StatisticsTestAuth extends ControllerAuth {
  String? owner = 'one@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;
  @override
  String? get currentAccount => owner;
  @override
  DataStorageLocation get preferredStorage => storage;
  void change({String? account, DataStorageLocation? location}) {
    if (account != null) owner = account;
    if (location != null) storage = location;
    notifyListeners();
  }
}

class StatisticsTestService extends ServiceRecordStatistics {
  Object? syncReadError, syncTotalError;
  final reads = <Completer<List<Map<String, dynamic>>>>[];
  final totals = <Completer<num>>[];
  final scopes = <(String, DataStorageLocation, String, bool)>[];
  final activeRequests = <bool Function()?>[];
  @override
  Future<List<Map<String, dynamic>>> read({
    required String owner,
    required DataStorageLocation storage,
    required String accountId,
    required RecordStatisticsKind kind,
    required DateTime now,
    String? currency,
    bool history = false,
    bool Function()? shouldContinue,
  }) {
    scopes.add((owner, storage, accountId, history));
    activeRequests.add(shouldContinue);
    if (syncReadError case final error?) throw error;
    final result = Completer<List<Map<String, dynamic>>>();
    reads.add(result);
    return result.future;
  }

  @override
  Future<num> readTotal({
    required String owner,
    required DataStorageLocation storage,
    required String accountId,
    required RecordStatisticsKind kind,
    String? currency,
  }) {
    if (syncTotalError case final error?) throw error;
    final result = Completer<num>();
    totals.add(result);
    return result.future;
  }

  void finish(int index, {num total = 100}) {
    reads[index].complete([
      if (scopes[index].$2 == DataStorageLocation.cloud)
        {'date': DateTime(2000).toIso8601String(), 'value': total - 5},
      {'date': DateTime.now().toIso8601String(), 'value': 5},
    ]);
    if (index < totals.length && !totals[index].isCompleted) {
      totals[index].complete(total);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 19, 15);
  Map<String, dynamic> row(DateTime date, Object value) => {
    'date': date.toIso8601String(),
    'value': value,
  };
  ModelRecordStatistics model(List<Map<String, dynamic>> rows, {num? total}) =>
      ModelRecordStatistics.fromRows(rows, now: now, totalOverride: total);
  test('empty ledger has twelve zero-filled calendar months', () {
    final result = model([]);
    expect([result.total, result.month, result.today], [0, 0, 0]);
    expect(result.months.length, 12);
    expect(result.months.first.month, DateTime(2025, 11));
    expect(result.months.last.month, DateTime(2026, 10));
    expect(result.months.every((m) => m.net == 0 && m.cumulative == 0), true);
  });
  test('period net uses the 12 chart buckets, not the full account total', () {
    final result = model([
      row(DateTime(2025, 10, 31), 100),
      row(DateTime(2025, 11, 1), 15.125),
      row(DateTime(2026, 10, 19), -3.0625),
      row(DateTime(2026, 11, 1), 200),
    ], total: 900);
    expect(result.periodNet, 12.0625);
    expect(result.total, 900);
    expect(result.months.last.cumulative, 112.0625);
  });
  test('month is a calendar month rather than rolling thirty days', () {
    final result = model([
      row(DateTime(2026, 9, 30, 23, 59), 100),
      row(DateTime(2026, 10), -20),
      row(DateTime(2026, 10, 31, 23, 59), 40),
      row(DateTime(2026, 11), 200),
    ]);
    expect(result.month, 20);
    expect(result.total, 320);
    expect(result.months.last.net, 20);
  });
  test('today includes midnight but excludes the following midnight', () {
    final result = model([
      row(DateTime(2026, 10, 18, 23, 59), 100),
      row(DateTime(2026, 10, 19), 10),
      row(DateTime(2026, 10, 19, 23, 59), -3),
      row(DateTime(2026, 10, 20), 20),
    ]);
    expect(result.today, 7);
    expect(result.month, 127);
  });
  test('cumulative chart includes history before the twelve-month window', () {
    final result = model([
      row(DateTime(2020), 1000),
      row(DateTime(2025, 11), -100),
      row(DateTime(2026, 1), 50),
      row(DateTime(2026, 10), -20),
    ]);
    expect(result.months.first.cumulative, 900);
    expect(result.months[1].net, 0);
    expect(result.months[1].cumulative, 900);
    expect(result.months.last.cumulative, 930);
    expect(result.months.last.net, -20);
  });
  test(
    'retained records follow their actual dates in month and today totals',
    () {
      final result = model([
        {...row(DateTime(2020), 100), 'primary_category': 'reserved'},
        row(DateTime(2026, 10, 19), -1),
      ]);
      expect([result.total, result.month, result.today], [99, -1, -1]);
    },
  );
  test('signed numeric strings preserve four decimal places', () {
    final result = model([row(now, '23.1234'), row(now, '-3.0001')]);
    expect(result.month, closeTo(20.1233, 0.0000001));
    expect(result.today, result.month);
  });
  test('missing or malformed dates do not enter statistics', () {
    expect(
      model([
        {'value': 50},
        {'date': 'bad', 'value': 10},
      ]).total,
      0,
    );
  });
  test('authoritative account total does not become month-only total', () {
    final result = model([row(now, 5)], total: 1000);
    expect(result.total, 1000);
    expect(result.month, 5);
  });
  test('December to January month boundaries are correct', () {
    final result = ModelRecordStatistics.fromRows([
      row(DateTime(2025, 12, 31, 23, 59), 9),
      row(DateTime(2026, 1), 4),
      row(DateTime(2026, 2), 8),
    ], now: DateTime(2026, 1, 1));
    expect(result.month, 4);
    expect(result.months.first.month, DateTime(2025, 2));
    expect(result.months.last.cumulative, 13);
  });

  group('controller ownership and lifecycle', () {
    late StatisticsTestAuth auth;
    late StatisticsTestService service;
    late ControllerRecordStatistics controller;
    setUp(() {
      auth = StatisticsTestAuth();
      service = StatisticsTestService();
      controller = ControllerRecordStatistics(
        auth: auth,
        accountId: 'a',
        kind: RecordStatisticsKind.accounting,
        currency: 'TWD',
        service: service,
      );
    });
    tearDown(() {
      if (!controller.notifierDisposed) controller.dispose();
      for (final read in service.reads) {
        if (!read.isCompleted) read.complete([]);
      }
      for (final total in service.totals) {
        if (!total.isCompleted) total.complete(0);
      }
      auth.dispose();
    });

    for (final kind in RecordStatisticsKind.values) {
      for (final readFails in [true, false]) {
        test(
          '$kind synchronous ${readFails ? 'detail' : 'total'} failure observes late sibling errors and retries',
          () async {
            controller.dispose();
            controller = ControllerRecordStatistics(
              auth: auth,
              accountId: 'a',
              kind: kind,
              service: service,
            );
            auth.storage = DataStorageLocation.local;
            final error = StateError('synchronous failure');
            if (readFails) {
              service.syncReadError = error;
            } else {
              service.syncTotalError = error;
            }
            await controller.load();
            expect(controller.error, same(error));
            expect(controller.loading, isFalse);
            if (readFails) {
              service.totals.single.completeError(StateError('late total'));
            } else {
              expect(service.activeRequests.single!(), isFalse);
              service.reads.single.completeError(StateError('late rows'));
            }
            await Future<void>.delayed(Duration.zero);
            expect(controller.error, same(error));
            service.syncReadError = null;
            service.syncTotalError = null;
            final retry = controller.load();
            service.reads.last.complete([]);
            service.totals.last.complete(42);
            await retry;
            expect(controller.error, isNull);
            expect(controller.data!.total, 42);
          },
        );
      }
      for (final oldFails in [false, true]) {
        test(
          '$kind updated known cloud total supersedes old summary (old fails=$oldFails)',
          () async {
            controller.dispose();
            controller = ControllerRecordStatistics(
              auth: auth,
              accountId: 'a',
              kind: kind,
              service: service,
            );
            final old = controller.load(knownTotal: 100);
            final fresh = controller.load(knownTotal: 0);
            expect(service.reads.length, 2);
            expect(service.activeRequests.first!(), isFalse);
            expect(service.totals, isEmpty);
            service.reads.last.complete([]);
            await fresh;
            expect(controller.data!.total, 0);
            final snapshot = controller.data;
            if (oldFails) {
              service.reads.first.completeError(StateError('obsolete'));
            } else {
              service.reads.first.complete([]);
            }
            await old;
            expect(controller.data, same(snapshot));
            expect(controller.error, isNull);
            expect(controller.loading, isFalse);
          },
        );
      }
    }
    test(
      'identical supplied totals still share one active summary request',
      () async {
        final first = controller.load(knownTotal: -12.5);
        final second = controller.load(knownTotal: -12.5);
        expect(second, same(first));
        expect(service.reads.length, 1);
        service.reads.single.complete([]);
        await Future.wait([first, second]);
        expect(controller.data!.total, 0);
      },
    );
    for (final local in [false, true]) {
      test(
        'ignored supplied total does not split ${local ? 'local' : 'history'} requests',
        () async {
          controller.dispose();
          auth.storage = local
              ? DataStorageLocation.local
              : DataStorageLocation.cloud;
          controller = ControllerRecordStatistics(
            auth: auth,
            accountId: 'a',
            kind: RecordStatisticsKind.accounting,
            service: service,
            history: !local,
          );
          final first = controller.load(knownTotal: 100);
          final second = controller.load(knownTotal: 200);
          expect(second, same(first));
          expect(service.reads.length, 1);
          service.reads.single.complete([]);
          if (local) service.totals.single.complete(7);
          await Future.wait([first, second]);
          expect(controller.data!.total, local ? 7 : 0);
        },
      );
    }

    test('cloud summary uses a single source for total and month', () async {
      final pending = controller.load();
      expect(controller.loading, true);
      expect(service.scopes.single, (
        'one@example.com',
        DataStorageLocation.cloud,
        'a',
        true,
      ));
      service.finish(0, total: 1000);
      await pending;
      expect(controller.data!.total, 1000);
      expect(controller.data!.month, 5);
      expect(controller.loading, false);
    });
    test('out-of-order requests cannot overwrite a newer result', () async {
      final first = controller.load();
      final second = controller.load(force: true);
      expect(service.reads.length, 1);
      service.finish(0, total: 100);
      await first;
      await Future<void>.delayed(Duration.zero);
      expect(
        controller.data,
        null,
      ); // A queued refresh must not publish the old snapshot.
      service.finish(1, total: 200);
      await second;
      expect(controller.data!.total, 200);
    });

    for (final total in <num>[0, -1234.5678, 9876]) {
      test('cloud summary ignores stale account total $total', () async {
        final pending = controller.load(knownTotal: total);
        expect(service.reads.length, 1);
        expect(service.totals, isEmpty);
        service.reads.single.complete([row(DateTime.now(), 5)]);
        await pending;
        expect(controller.data!.total, 5);
        expect(controller.data!.month, 5);
        expect(controller.loading, false);
      });
    }

    test(
      'retry fetches a fresh aggregate without a second total query',
      () async {
        final pending = controller.load(knownTotal: 123);
        service.reads.single.completeError(StateError('month failed'));
        await pending;
        expect(controller.error, isNotNull);
        final retry = controller.retry();
        expect(service.totals, isEmpty);
        service.reads.last.complete([row(DateTime.now(), 456)]);
        await retry;
        expect(controller.data!.total, 456);
        expect(controller.error, null);
      },
    );

    test(
      'mode switch does not reuse cloud total for local statistics',
      () async {
        final old = controller.load(knownTotal: 999);
        auth.change(location: DataStorageLocation.local);
        expect(service.scopes.last.$2, DataStorageLocation.local);
        expect(service.totals.length, 1);
        service.reads.last.complete([]);
        service.totals.single.complete(20);
        await Future<void>.delayed(Duration.zero);
        service.reads.first.complete([]);
        await old;
        expect(controller.data!.total, 20);
      },
    );

    test(
      'local load retains its own total calculation even if total is supplied',
      () async {
        auth.change(location: DataStorageLocation.local);
        service.finish(0, total: 7);
        await Future<void>.delayed(Duration.zero);
        final pending = controller.load(knownTotal: 999);
        expect(service.totals.length, 2);
        service.finish(1, total: 8);
        await pending;
        expect(controller.data!.total, 8);
      },
    );
    test('ordinary concurrent loads share one aggregate query', () async {
      final first = controller.load();
      final others = List.generate(8, (_) => controller.load());
      expect(others.every((future) => identical(future, first)), true);
      expect(service.reads.length, 1);
      expect(service.totals, isEmpty);
      service.finish(0);
      await Future.wait([first, ...others]);
      final fresh = controller.load();
      expect(
        service.reads.length,
        2,
      ); // No long-lived stale cache after completion.
      service.finish(1);
      await fresh;
    });
    test('multiple forced refreshes queue just one fresh read', () async {
      final first = controller.load();
      final forced = List.generate(6, (_) => controller.load(force: true));
      service.finish(0);
      await first;
      await Future<void>.delayed(Duration.zero);
      expect(service.reads.length, 2);
      service.finish(1, total: 222);
      await Future.wait(forced);
      expect(controller.data!.total, 222);
    });
    test(
      'account switch clears data and ignores the previous account response',
      () async {
        final pending = controller.load();
        auth.change(account: 'two@example.com');
        service.finish(0);
        await pending;
        expect(controller.data, null);
        await controller.load();
        expect(service.reads.length, 1);
      },
    );
    test(
      'storage switch reloads only the selected storage and ignores old response',
      () async {
        final old = controller.load();
        auth.change(location: DataStorageLocation.local);
        expect(service.scopes.last.$2, DataStorageLocation.local);
        service.reads.last.complete([]);
        service.totals.single.complete(20);
        await Future<void>.delayed(Duration.zero);
        service.finish(0, total: 999);
        await old;
        expect(controller.data!.total, 20);
      },
    );
    test('dispose safely ignores pending responses', () async {
      final pending = controller.load();
      expect(service.activeRequests.single!(), true);
      controller.dispose();
      expect(service.activeRequests.single!(), false);
      service.finish(0);
      await pending;
      expect(controller.data, null);
    });

    for (final kind in RecordStatisticsKind.values) {
      test('$kind history predicate expires on owner switch', () async {
        controller.dispose();
        controller = ControllerRecordStatistics(
          auth: auth,
          accountId: 'a',
          kind: kind,
          history: true,
          service: service,
        );
        final pending = controller.load();
        expect(service.activeRequests.single!(), true);
        auth.change(account: 'two@example.com');
        expect(service.activeRequests.single!(), false);
        service.reads.single.complete([]);
        await pending;
        expect(controller.data, null);
      });
      test(
        '$kind timeout stops history pagination before a late result',
        () async {
          controller.dispose();
          controller = ControllerRecordStatistics(
            auth: auth,
            accountId: 'a',
            kind: kind,
            history: true,
            service: service,
            requestTimeout: const Duration(milliseconds: 5),
          );
          await controller.load();
          expect(controller.error, isA<TimeoutException>());
          expect(service.activeRequests.single!(), false);
          service.reads.single.complete([row(DateTime.now(), 999)]);
          await Future<void>.delayed(Duration.zero);
          expect(controller.data, null);
        },
      );
    }
    test('failed reads expose retry state and retry can recover', () async {
      final pending = controller.load();
      service.reads[0].completeError(StateError('offline'));
      expect(service.totals, isEmpty);
      await pending;
      expect(controller.error, isA<StateError>());
      expect(controller.loading, false);
      final retry = controller.load();
      service.finish(1);
      await retry;
      expect(controller.error, null);
      expect(controller.data, isNotNull);
    });

    for (final kind in RecordStatisticsKind.values) {
      for (final totalFailsFirst in [false, true]) {
        test(
          '$kind fail-fast totalFirst=$totalFailsFirst allows retry while old request is pending',
          () async {
            controller.dispose();
            controller = ControllerRecordStatistics(
              auth: auth,
              accountId: 'a',
              kind: kind,
              service: service,
            );
            auth.storage = DataStorageLocation.local;
            final first = controller.load();
            final failure = StateError('first failure');
            if (totalFailsFirst) {
              service.totals.first.completeError(failure);
            } else {
              service.reads.first.completeError(failure);
            }
            // The other request intentionally remains unresolved. No real clock
            // delay is needed to release loading; timeout guards a regression.
            await first.timeout(const Duration(seconds: 2));
            expect(controller.loading, false);
            expect(controller.error, same(failure));
            expect(service.activeRequests.first!(), false);
            expect(controller.data, null);

            final retry = controller.load();
            expect(service.reads.length, 2);
            expect(service.totals.length, 2);
            service.reads.last.complete([row(DateTime.now(), 3)]);
            service.totals.last.complete(17);
            await retry;
            expect(controller.data!.total, 17);
            expect(controller.error, null);

            // Late failures from the abandoned sibling must be observed but
            // cannot erase the successful retry or create an unhandled error.
            if (totalFailsFirst) {
              service.reads.first.completeError(StateError('late old detail'));
            } else {
              service.totals.first.completeError(StateError('late old total'));
            }
            await Future<void>.delayed(Duration.zero);
            expect(controller.data!.total, 17);
            expect(controller.error, null);
            expect(controller.loading, false);
          },
        );
      }
    }
    test('synchronous logout notification starts no remote work', () async {
      controller.addListener(() {
        if (controller.loading) auth.change(account: 'other@example.com');
      });
      await controller.load();
      expect(service.reads, isEmpty);
      expect(service.totals, isEmpty);
    });
    test(
      'history reads all dates and needs no second account-total request',
      () async {
        controller.dispose();
        controller = ControllerRecordStatistics(
          auth: auth,
          accountId: 'a',
          kind: RecordStatisticsKind.points,
          service: service,
          history: true,
        );
        final pending = controller.load();
        expect(service.scopes.single.$4, true);
        expect(service.totals, isEmpty);
        service.reads.single.complete([
          row(DateTime(2020), 100),
          row(DateTime.now(), -5),
        ]);
        await pending;
        expect(controller.data!.total, 95);
      },
    );
  });

  group('local statistics source', () {
    late Database db;
    late LocalDataStore store;
    late ServiceRecordStatistics service;
    var sequence = 0;
    const owner = 'one@example.com';
    Future<void> put(
      String id, {
      String user = owner,
      String account = 'a',
      String currency = 'TWD',
      num value = 10,
      DateTime? date,
      String table = TableNames.accountingDetail,
    }) => store.put(
      owner: user,
      resource: table,
      id: id,
      data: {
        'id': id,
        'account_id': account,
        'currency': currency,
        'value': value,
        'date': (date ?? now).toIso8601String(),
      },
    );
    Future<List<Map<String, dynamic>>> read({
      bool history = false,
      RecordStatisticsKind kind = RecordStatisticsKind.accounting,
    }) => service.read(
      owner: owner,
      storage: DataStorageLocation.local,
      accountId: 'a',
      kind: kind,
      now: now,
      currency: 'TWD',
      history: history,
    );
    setUp(() async {
      db = await databaseFactoryMemory.openDatabase('statistics-${sequence++}');
      store = LocalDataStore.withDatabase(db);
      service = ServiceRecordStatistics(localStore: store);
      for (final table in [
        TableNames.accountingAccount,
        TableNames.pointRecordAccount,
      ]) {
        await store.put(
          owner: owner,
          resource: table,
          id: 'a',
          data: {'id': 'a', 'account': 'Test account', 'is_valid': true},
        );
      }
    });
    tearDown(() => db.close());
    test(
      'disabled legacy flags and missing account do not expose totals',
      () async {
        await put('old-detail');
        expect(await read(), isNotEmpty);
        for (final invalid in [false, 'false', 0, '0']) {
          await store.put(
            owner: owner,
            resource: TableNames.accountingAccount,
            id: 'a',
            data: {'id': 'a', 'account': 'Test account', 'is_valid': invalid},
          );
          await expectLater(
            read(),
            throwsA(isA<StatisticsAccountUnavailable>()),
          );
        }
        await store.delete(
          owner: owner,
          resource: TableNames.accountingAccount,
          id: 'a',
        );
        await expectLater(read(), throwsA(isA<StatisticsAccountUnavailable>()));
      },
    );
    test(
      'local month excludes other users, accounts, currencies and months',
      () async {
        await put('mine');
        await put('other-owner', user: 'two@example.com');
        await put('other-account', account: 'b');
        await put('USD', currency: 'USD');
        await put('old', date: DateTime(2026, 9, 30));
        await put('next', date: DateTime(2026, 11));
        expect((await read()).map((r) => r['value']), [10]);
        expect((await read(history: true)).length, 3);
      },
    );
    test(
      'local total includes all historical dates for the same currency',
      () async {
        await put('old', date: DateTime(2020), value: 100);
        await put('new', value: -5);
        await put('usd', currency: 'USD', value: 999);
        expect(
          await service.readTotal(
            owner: owner,
            storage: DataStorageLocation.local,
            accountId: 'a',
            kind: RecordStatisticsKind.accounting,
            currency: 'TWD',
          ),
          95,
        );
      },
    );
    test(
      'points read only points resource and do not apply currency filtering',
      () async {
        await put('finance');
        await put(
          'points',
          table: TableNames.pointRecordDetail,
          currency: '',
          value: -2,
        );
        expect(
          (await read(kind: RecordStatisticsKind.points)).single['value'],
          -2,
        );
      },
    );
  });
}
