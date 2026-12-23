import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/controller_accounting_detail.dart';
import 'package:life_pilot/accounting/model_accounting_detail.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/point_record/controller_point_record_detail.dart';
import 'package:life_pilot/point_record/model_point_record_detail.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';

class _Auth extends ControllerAuth {
  String account = 'a@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;

  @override
  String get currentAccount => account;

  @override
  DataStorageLocation get preferredStorage => storage;

  void changeAccount() {
    account = 'b@example.com';
    notifyListeners();
  }
}

class _Accounting extends ServiceAccounting {
  final requests = <Completer<LedgerExplorerPage<ModelAccountingDetail>>>[];
  final offsets = <int>[];
  final deleted = <String>[];
  int saves = 0;
  Object? saveError;

  @override
  Future<void> insertRecordsBatch({
    required String accountId,
    required String type,
    required List<AccountingPreview> records,
    required String? currency,
  }) async {
    if (saveError case final error?) throw error;
    saves++;
  }

  @override
  Future<void> deleteAccountingDetail({required String detailId}) async {
    deleted.add(detailId);
  }

  @override
  Future<void> updateAccountingDetail({
    required String detailId,
    required num newValue,
    required String newCurrency,
    required String newDescription,
    required DateTime newDate,
    required String newPrimaryCategory,
    String? newSecondaryCategory,
  }) async {
    if (saveError case final error?) throw error;
    saves++;
  }

  @override
  Future<LedgerExplorerPage<ModelAccountingDetail>> fetchExplorerPage({
    required String accountId,
    required String type,
    required LedgerExplorerFilter filter,
    required int offset,
  }) {
    offsets.add(offset);
    final request = Completer<LedgerExplorerPage<ModelAccountingDetail>>();
    requests.add(request);
    return request.future;
  }
}

class _Points extends ServicePointRecord {
  final requests = <Completer<LedgerExplorerPage<ModelPointRecordDetail>>>[];
  final offsets = <int>[];
  final deleted = <String>[];
  int saves = 0;
  Object? saveError;

  @override
  Future<void> insertRecordsBatch({
    required String accountId,
    required String type,
    required List<PointRecordPreview> records,
  }) async {
    if (saveError case final error?) throw error;
    saves++;
  }

  @override
  Future<void> updatePointRecordDetail({
    required String detailId,
    required int newValue,
    required String newDescription,
    required DateTime newDate,
    required String newPrimaryCategory,
    String? newSecondaryCategory,
  }) async {
    if (saveError case final error?) throw error;
    saves++;
  }

  @override
  Future<void> deletePointRecordDetail({required String detailId}) async {
    deleted.add(detailId);
  }

  @override
  Future<LedgerExplorerPage<ModelPointRecordDetail>> fetchExplorerPage({
    required String accountId,
    required String type,
    required LedgerExplorerFilter filter,
    required int offset,
  }) {
    offsets.add(offset);
    final request = Completer<LedgerExplorerPage<ModelPointRecordDetail>>();
    requests.add(request);
    return request.future;
  }
}

ModelAccountingDetail _accountingRow(
  String id,
  DateTime date, {
  String category = 'food',
}) => ModelAccountingDetail(
  id: id,
  accountId: 'account',
  createdAt: date,
  date: date,
  primaryCategory: category,
  description: id,
  type: 'balance',
  value: 1,
  currency: 'TWD',
  balance: 2,
);

ModelPointRecordDetail _pointRow(String id, DateTime date) =>
    ModelPointRecordDetail(
      id: id,
      accountId: 'account',
      createdAt: date,
      date: date,
      primaryCategory: 'task',
      description: id,
      type: 'points',
      value: 1,
      points: 2,
    );

void main() {
  test('accounting edit removes a moved row and rejects old reads', () async {
    final service = _Accounting();
    final controller = ControllerAccountingDetail(
      service: service,
      auth: null,
      accountId: 'account',
    );
    addTearDown(controller.dispose);
    final date = DateTime(2026, 1, 1);
    final oldRow = _accountingRow('edited', date);
    final keep = _accountingRow('keep', date);
    final first = controller.explore(
      const LedgerExplorerFilter(category: 'food'),
    );
    service.requests.single.complete(
      LedgerExplorerPage(
        rows: [oldRow, keep],
        nextOffset: null,
        totals: (positive: 2, negative: 0),
      ),
    );
    await first;
    final old = controller.loadToday();
    final draft = AccountingPreview(
      id: 'edited',
      description: 'changed',
      value: 3,
      date: date,
      currency: 'TWD',
      exchangeRate: null,
      primaryCategory: 'transport',
    );
    await controller.updateAccountingDetail(draft, reloadDetails: false);
    final feedback = controller.editorFeedbackAfterSave(draft);
    expect(feedback.outsideFilter, isTrue);
    expect(controller.todayRecords.map((row) => row.id), ['keep']);
    service.requests[1].complete(
      LedgerExplorerPage(rows: [oldRow], nextOffset: null),
    );
    await old;
    expect(controller.todayRecords.map((row) => row.id), ['keep']);
    service.requests[2].completeError(StateError('read failed'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.explorerError, isA<StateError>());
    final issue = (await feedback.issues)!.single;
    final retry = issue.retry!.call();
    service.requests[3].complete(
      LedgerExplorerPage(
        rows: [keep],
        nextOffset: null,
        totals: (positive: 1, negative: 0),
      ),
    );
    await retry;
    expect(service.saves, 1);
    expect(controller.explorerTotals, (positive: 1, negative: 0));
    expect(service.saves, 1);
  });

  test(
    'points edit reorders the visible row before the read returns',
    () async {
      final service = _Points();
      final controller = ControllerPointRecordDetail(
        service: service,
        auth: null,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final date = DateTime(2026, 1, 1);
      final first = controller.loadToday();
      final other = _pointRow('other', date);
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [other, _pointRow('edited', date)],
          nextOffset: null,
        ),
      );
      await first;
      await controller.updatePointRecordDetail(
        PointRecordPreview(
          id: 'edited',
          description: 'changed',
          value: 3,
          date: date.add(const Duration(days: 1)),
          primaryCategory: 'task',
        ),
      );
      expect(controller.todayRecords.map((row) => row.id), ['edited', 'other']);
      expect(controller.todayRecords.first.description, 'changed');
      expect(controller.todayRecords.first.value, 3);
      service.requests.last.complete(
        LedgerExplorerPage(
          rows: [controller.todayRecords.first, other],
          nextOffset: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);
    },
  );

  test('accounting insert and subsequent refresh fail independently', () async {
    final service = _Accounting();
    final controller = ControllerAccountingDetail(
      service: service,
      auth: null,
      accountId: 'account',
    );
    addTearDown(controller.dispose);
    final draft = AccountingPreview(
      description: 'saved',
      value: -2,
      currency: 'TWD',
      exchangeRate: null,
    );
    final failure = StateError('offline');
    service.saveError = failure;
    await expectLater(
      controller.commitRecords([draft]),
      throwsA(same(failure)),
    );
    expect(service.requests, isEmpty);

    service.saveError = null;
    await controller.commitRecords([draft]);
    expect(service.requests.single.isCompleted, isFalse);
    service.requests.single.completeError(failure);
    await Future<void>.delayed(Duration.zero);
    expect(controller.explorerError, same(failure));

    final retry = controller.loadToday(force: true);
    await Future<void>.delayed(Duration.zero);
    service.requests.last.complete(
      LedgerExplorerPage(
        rows: [_accountingRow('saved', DateTime.now())],
        accountTotal: 2,
        nextOffset: null,
      ),
    );
    await retry;
    expect(service.saves, 1);
    expect(controller.explorerError, isNull);
    expect(controller.todayRecords.single.id, 'saved');
  });

  test('point edit and subsequent refresh fail independently', () async {
    final service = _Points();
    final controller = ControllerPointRecordDetail(
      service: service,
      auth: null,
      accountId: 'account',
    );
    addTearDown(controller.dispose);
    final draft = PointRecordPreview(
      id: 'updated',
      description: 'edited',
      value: 2,
      date: DateTime.now(),
    );
    final failure = StateError('offline');
    service.saveError = failure;
    await expectLater(
      controller.updatePointRecordDetail(draft),
      throwsA(same(failure)),
    );
    expect(service.requests, isEmpty);

    service.saveError = null;
    await controller.updatePointRecordDetail(draft);
    expect(service.requests.single.isCompleted, isFalse);
    service.requests.single.completeError(failure);
    await Future<void>.delayed(Duration.zero);
    expect(controller.explorerError, same(failure));

    final retry = controller.loadToday(force: true);
    await Future<void>.delayed(Duration.zero);
    service.requests.last.complete(
      LedgerExplorerPage(
        rows: [_pointRow('updated', DateTime.now())],
        accountTotal: 2,
        nextOffset: null,
      ),
    );
    await retry;
    expect(service.saves, 1);
    expect(controller.explorerError, isNull);
    expect(controller.todayRecords.single.id, 'updated');
  });

  test(
    'points form defaults do not wait for an unrelated filter read',
    () async {
      final service = _Points();
      final controller = ControllerPointRecordDetail(
        service: service,
        auth: null,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final initial = controller.loadToday();
      final last = _pointRow('most-recent', DateTime.now());
      service.requests.single.complete(
        LedgerExplorerPage(rows: [last], nextOffset: null, latest: last),
      );
      await initial;

      final filtering = controller.explore(
        const LedgerExplorerFilter(keyword: 'unrelated'),
      );
      expect((await controller.readManualEntryDefaults())?.id, last.id);
      expect(service.requests.last.isCompleted, isFalse);
      service.requests.last.complete(
        LedgerExplorerPage(rows: [], nextOffset: null, latest: last),
      );
      await filtering;
    },
  );

  test(
    'saving points returns while the refreshed list is still pending',
    () async {
      final service = _Points();
      var changes = 0;
      final controller = ControllerPointRecordDetail(
        service: service,
        auth: null,
        accountId: 'account',
        onRecordsChanged: () => changes++,
      );
      addTearDown(controller.dispose);
      final draft = PointRecordPreview(description: 'saved', value: 2);
      final first = controller.commitRecords([draft]);
      await first;
      expect(changes, 1);
      expect(service.saves, 1);
      expect(service.requests.single.isCompleted, isFalse);
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [_pointRow('saved', DateTime.now())],
          nextOffset: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.todayRecords.single.id, 'saved');
      await controller.commitRecords([draft], reloadDetails: false);
      expect(changes, 2);
      expect(service.requests, hasLength(1));
    },
  );

  test(
    'accounting delete while loading replaces the stale detail page',
    () async {
      final service = _Accounting();
      final controller = ControllerAccountingDetail(
        service: service,
        auth: null,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final initial = controller.loadToday();
      expect(await controller.deleteAccountingDetail('deleted'), isTrue);
      expect(service.deleted, ['deleted']);
      expect(service.requests, hasLength(2));
      final date = DateTime.now();
      service.requests.first.complete(
        LedgerExplorerPage(
          rows: [_accountingRow('deleted', date)],
          accountTotal: 10,
          nextOffset: null,
        ),
      );
      await initial;
      await Future<void>.delayed(Duration.zero);
      expect(controller.todayRecords, isEmpty);
      expect(service.requests, hasLength(2));
      service.requests.last.complete(
        LedgerExplorerPage(
          rows: [_accountingRow('fresh', date)],
          accountTotal: 2,
          nextOffset: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.todayRecords.single.id, 'fresh');
    },
  );

  test('points delete while loading replaces the stale detail page', () async {
    final service = _Points();
    final controller = ControllerPointRecordDetail(
      service: service,
      auth: null,
      accountId: 'account',
    );
    addTearDown(controller.dispose);
    final initial = controller.loadToday();
    expect(await controller.deletePointRecordDetail('deleted'), isTrue);
    expect(service.deleted, ['deleted']);
    expect(service.requests, hasLength(2));
    final date = DateTime.now();
    service.requests.first.complete(
      LedgerExplorerPage(
        rows: [_pointRow('deleted', date)],
        accountTotal: 10,
        nextOffset: null,
      ),
    );
    await initial;
    await Future<void>.delayed(Duration.zero);
    expect(controller.todayRecords, isEmpty);
    expect(service.requests, hasLength(2));
    service.requests.last.complete(
      LedgerExplorerPage(
        rows: [_pointRow('fresh', date)],
        accountTotal: 2,
        nextOffset: null,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.todayRecords.single.id, 'fresh');
  });

  test(
    'accounting refresh failure after deleting only retries the read',
    () async {
      final service = _Accounting();
      final controller = ControllerAccountingDetail(
        service: service,
        auth: null,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final date = DateTime.now();
      final seed = controller.loadToday();
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [
            _accountingRow('deleted', date),
            _accountingRow('retained', date),
          ],
          nextOffset: 2,
        ),
      );
      await seed;
      expect(await controller.deleteAccountingDetail('deleted'), isTrue);
      service.requests.last.completeError(StateError('refresh failed'));
      await Future<void>.delayed(Duration.zero);
      expect(controller.explorerError, isA<StateError>());
      expect(controller.todayRecords.single.id, 'retained');
      await controller.loadMore();
      expect(service.offsets, [0, 0]);

      final retry = controller.retryExplorer();
      service.requests.last.complete(
        LedgerExplorerPage(
          rows: [_accountingRow('retained', date)],
          accountTotal: 123,
          nextOffset: 1,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(service.offsets, [0, 0, 0, 1]);
      service.requests.last.complete(
        LedgerExplorerPage(
          rows: [_accountingRow('refilled', date)],
          nextOffset: null,
        ),
      );
      await retry;
      expect(controller.todayRecords.map((row) => row.id), [
        'retained',
        'refilled',
      ]);
      expect(service.deleted, ['deleted']);
      expect(controller.explorerError, isNull);
      expect(controller.total, 123);
    },
  );

  test(
    'accounting pages include the next cursor without metadata probes',
    () async {
      final auth = _Auth();
      final service = _Accounting();
      final controller = ControllerAccountingDetail(
        service: service,
        auth: auth,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final firstDate = DateTime(2026, 11, 16);
      final nextDate = DateTime(2026, 9, 15);

      final initial = controller.loadToday();
      expect(service.requests, hasLength(1));
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [_accountingRow('new', firstDate)],
          accountTotal: 10,
          totals: (positive: 7, negative: -2),
          nextOffset: 1,
        ),
      );
      await initial;
      expect(controller.hasMore, isTrue);

      final more = controller.loadMore();
      expect(service.requests, hasLength(2));
      service.requests.last.complete(
        LedgerExplorerPage(
          rows: [_accountingRow('old', nextDate)],
          accountTotal: 10,
          nextOffset: null,
        ),
      );
      await more;
      expect(controller.todayRecords.map((row) => row.id), ['new', 'old']);
      expect(controller.hasMore, isFalse);
      expect(service.offsets, [0, 1]);
      expect(controller.explorerTotals, (positive: 7, negative: -2));
    },
  );

  test(
    'one accounting load-more skips duplicate-only pages until a new row',
    () async {
      final auth = _Auth();
      final service = _Accounting();
      final controller = ControllerAccountingDetail(
        service: service,
        auth: auth,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final recent = DateTime(2026, 7, 5);
      final reservedDate = DateTime(2026, 2, 11);
      final secondCursor = DateTime(2026, 7, 3);

      final initial = controller.loadToday();
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [
            _accountingRow('reserved', reservedDate, category: 'reserved'),
            _accountingRow('recent', recent),
          ],
          accountTotal: 10,
          nextOffset: 1,
        ),
      );
      await initial;
      expect(controller.todayRecords.map((row) => row.id), [
        'reserved',
        'recent',
      ]);

      final more = controller.loadMore();
      service.requests[1].complete(
        LedgerExplorerPage(
          rows: [
            _accountingRow('reserved', reservedDate, category: 'reserved'),
          ],
          accountTotal: 10,
          nextOffset: 2,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(service.requests, hasLength(3));
      service.requests[2].complete(
        LedgerExplorerPage(
          rows: [_accountingRow('older', secondCursor)],
          accountTotal: 10,
          nextOffset: null,
        ),
      );
      await more;

      expect(controller.todayRecords.map((row) => row.id), [
        'reserved',
        'recent',
        'older',
      ]);
      expect(controller.hasMore, isFalse);
      expect(service.offsets, [0, 1, 2]);
    },
  );

  test('point pages include the next cursor without metadata probes', () async {
    final auth = _Auth();
    final service = _Points();
    final controller = ControllerPointRecordDetail(
      service: service,
      auth: auth,
      accountId: 'account',
    );
    addTearDown(controller.dispose);
    final firstDate = DateTime(2026, 11, 16);
    final nextDate = DateTime(2026, 9, 15);

    final initial = controller.loadToday();
    service.requests.single.complete(
      LedgerExplorerPage(
        rows: [_pointRow('new', firstDate)],
        accountTotal: 10,
        nextOffset: 1,
      ),
    );
    await initial;
    final more = controller.loadMore();
    expect(service.requests, hasLength(2));
    service.requests.last.complete(
      LedgerExplorerPage(
        rows: [_pointRow('old', nextDate)],
        accountTotal: 10,
        nextOffset: null,
      ),
    );
    await more;
    expect(controller.todayRecords.map((row) => row.id), ['new', 'old']);
    expect(controller.hasMore, isFalse);
    expect(service.offsets, [0, 1]);
  });

  test('late accounting page is ignored after account switch', () async {
    final auth = _Auth();
    final service = _Accounting();
    final controller = ControllerAccountingDetail(
      service: service,
      auth: auth,
      accountId: 'account',
    );
    addTearDown(controller.dispose);

    final loading = controller.loadToday();
    auth.changeAccount();
    service.requests.single.complete(
      LedgerExplorerPage(
        rows: [_accountingRow('stale', DateTime(2026, 11, 16))],
        accountTotal: 1,
        nextOffset: null,
      ),
    );
    await loading;
    expect(controller.todayRecords, isEmpty);
    expect(controller.isLoading, isFalse);
  });

  test(
    'point retry keeps the loaded viewport but a changed filter resets it',
    () async {
      final service = _Points();
      final controller = ControllerPointRecordDetail(
        service: service,
        auth: null,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final initial = controller.explore(
        const LedgerExplorerFilter(
          keyword: 'food',
          categoryKeys: {'food', 'other'},
        ),
      );
      final row = _pointRow('visible', DateTime.now());
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [row],
          nextOffset: null,
          totals: (positive: 2, negative: 0),
        ),
      );
      await initial;
      final viewport = controller.viewportRevision;
      final failed = controller.explore(
        const LedgerExplorerFilter(
          keyword: ' FOOD ',
          categoryKeys: {'other', 'food'},
        ),
      );
      expect(controller.viewportRevision, same(viewport));
      expect(controller.todayRecords.single.id, row.id);
      service.requests.last.completeError(StateError('offline'));
      await failed;
      expect(controller.todayRecords.single.id, row.id);
      final retry = controller.retryExplorer();
      expect(controller.viewportRevision, same(viewport));
      expect(controller.todayRecords.single.id, row.id);
      service.requests.last.complete(
        LedgerExplorerPage(rows: [row], nextOffset: null),
      );
      await retry;

      final changed = controller.explore(
        const LedgerExplorerFilter(positive: false),
      );
      expect(controller.viewportRevision, isNot(same(viewport)));
      expect(controller.todayRecords, isEmpty);
      service.requests.last.complete(
        const LedgerExplorerPage(rows: [], nextOffset: null),
      );
      await changed;
    },
  );

  test('failed point first page can retry', () async {
    final auth = _Auth();
    final service = _Points();
    final controller = ControllerPointRecordDetail(
      service: service,
      auth: auth,
      accountId: 'account',
    );
    addTearDown(controller.dispose);

    final failed = controller.loadToday();
    service.requests.single.completeError(StateError('offline'));
    await expectLater(failed, throwsStateError);
    expect(controller.isLoading, isFalse);

    final retried = controller.loadToday();
    service.requests.last.complete(
      LedgerExplorerPage(
        rows: [_pointRow('fresh', DateTime(2026, 11, 16))],
        accountTotal: 1,
        nextOffset: null,
      ),
    );
    await retried;
    expect(controller.todayRecords.single.id, 'fresh');
  });

  test(
    'failed point next page retains totals and retries the same offset',
    () async {
      final service = _Points();
      final controller = ControllerPointRecordDetail(
        service: service,
        auth: null,
        accountId: 'account',
      );
      addTearDown(controller.dispose);
      final first = controller.explore(
        const LedgerExplorerFilter(positive: true),
      );
      service.requests.single.complete(
        LedgerExplorerPage(
          rows: [_pointRow('first', DateTime(2026, 11, 16))],
          totals: (positive: 10, negative: 0),
          nextOffset: 40,
        ),
      );
      await first;
      expect(controller.pageFooter, LedgerAccountFooter.more);
      final failed = controller.loadMore();
      service.requests.last.completeError(
        StateError('temporarily unavailable'),
      );
      await failed;
      expect(controller.pageFooter, LedgerAccountFooter.retry);
      expect(controller.explorerTotals, (positive: 10, negative: 0));
      expect(controller.todayRecords.single.id, 'first');
      final retry = controller.loadMore();
      service.requests.last.complete(
        LedgerExplorerPage(
          rows: [_pointRow('second', DateTime(2026, 10, 16))],
          nextOffset: null,
        ),
      );
      await retry;
      expect(controller.pageFooter, LedgerAccountFooter.exhausted);
      expect(service.offsets, [0, 40, 40]);
      expect(controller.todayRecords.map((row) => row.id), ['first', 'second']);
      expect(controller.explorerTotals, (positive: 10, negative: 0));
    },
  );
}
