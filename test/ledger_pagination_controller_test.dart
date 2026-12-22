import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';

void main() {
  test(
    'committed edit removes a moved account and rejects stale append',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<int>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(() {
        pager.dispose();
        access.dispose();
      });
      final stalePage = Completer<LedgerExplorerPage<int>>();
      final rows = [1, 2, 3, 4, 5, 6];
      final offsets = <int>[];
      var moved = false;
      var fail = false;
      Future<LedgerExplorerPage<int>> read(int offset) async {
        offsets.add(offset);
        if (!moved && offset == 4) return stalePage.future;
        if (fail) throw StateError('temporary read error');
        return LedgerExplorerPage(
          rows: rows.skip(offset).take(2).toList(),
          nextOffset: rows.length > offset + 2 ? offset + 2 : null,
        );
      }

      await pager.start(read, scope: 'search/category');
      await pager.loadMore();
      final viewport = pager.viewportRevision;
      final stale = pager.loadMore();
      moved = fail = true;
      rows.remove(2);
      final refresh = pager.refreshAfterWrite((row) => row == 2 ? null : row);
      expect(pager.page!.rows, [1, 3, 4]);
      expect(await refresh, isFalse);
      stalePage.complete(const LedgerExplorerPage(rows: [2], nextOffset: null));
      await stale;
      expect(pager.page!.rows, [1, 3, 4]);
      fail = false;
      await pager.retry();
      expect(offsets, [0, 2, 4, 0, 0, 2]);
      expect(pager.page!.rows, [1, 3, 4, 5]);
      expect(pager.viewportRevision, same(viewport));
    },
  );

  test(
    'retry retains the failed filter before pending input is applied',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<String>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(() {
        pager.dispose();
        access.dispose();
      });
      final queries = <String>[];
      var fail = true;
      Future<void> apply(String filter) => pager.start((_) async {
        queries.add(filter);
        if (fail) throw StateError('read failed');
        return LedgerExplorerPage(rows: [filter], nextOffset: null);
      }, scope: filter);
      await apply('first search');
      final viewport = pager.viewportRevision;
      const pendingInput = 'new search';
      fail = false;
      await pager.retry();
      expect(queries, ['first search', 'first search']);
      expect(pager.viewportRevision, same(viewport));
      expect(pager.page!.rows, ['first search']);
      await apply(pendingInput);
      expect(pager.page!.rows, [pendingInput]);
      expect(pager.viewportRevision, isNot(same(viewport)));
    },
  );

  test(
    'currency refresh supersedes an old page read and retries only reads',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<String>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(() {
        pager.dispose();
        access.dispose();
      });
      final oldPage = Completer<LedgerExplorerPage<String>>();
      var failRefresh = false;
      var changedCurrency = false;
      var reads = 0;
      Future<LedgerExplorerPage<String>> read(int offset) async {
        reads++;
        if (failRefresh) throw StateError('read failed');
        if (offset == 2) {
          return oldPage.future;
        }
        return LedgerExplorerPage(
          rows: offset == 0 ? [changedCurrency ? 'JPY' : 'TWD'] : ['second'],
          nextOffset: offset < 2 ? offset + 1 : null,
        );
      }

      await pager.start(read, scope: 'account/search/category');
      final viewport = pager.viewportRevision;
      await pager.loadMore();
      final stale = pager.loadMore();
      changedCurrency = true;
      failRefresh = true;
      String patch(String row) => row == 'TWD' ? 'JPY' : row;
      await expectLater(pager.reconcileVisibleRows(patch), throwsStateError);
      expect(pager.page!.rows, ['TWD', 'second']);
      failRefresh = false;
      await pager.reconcileVisibleRows(patch);
      oldPage.complete(
        const LedgerExplorerPage(rows: ['old page'], nextOffset: null),
      );
      await stale;
      expect(pager.page!.rows, ['JPY', 'second']);
      expect(pager.page!.nextOffset, 2);
      expect(pager.viewportRevision, same(viewport));
      expect(pager.navigationState.requestedMore, isTrue);
      expect(reads, 6);
    },
  );

  test('deleted account stays hidden if the refresh fails', () async {
    final access = ValueNotifier(true);
    final pager = ControllerLedgerPagination<int>(
      canRead: () => access.value,
      accessChanges: access,
    );
    addTearDown(() {
      pager.dispose();
      access.dispose();
    });
    const scope = 'accounts/filter';
    final rows = [1, 2, 3, 4, 5];
    var fail = false;
    final offsets = <int>[];
    Future<LedgerExplorerPage<int>> read(int offset) async {
      offsets.add(offset);
      if (fail) throw StateError('refresh failed');
      return LedgerExplorerPage(
        rows: rows.skip(offset).take(2).toList(),
        nextOffset: rows.length > offset + 2 ? offset + 2 : null,
      );
    }

    await pager.start(read, scope: scope);
    await pager.loadMore();
    final viewport = pager.viewportRevision;
    rows.remove(1);
    fail = true;
    expect(
      await pager.refreshAfterWrite((row) => row == 1 ? null : row),
      false,
    );
    expect(pager.page?.rows, [2, 3, 4]);
    expect(pager.viewportRevision, same(viewport));
    await pager.loadMore();
    expect(offsets, [0, 2, 0]);
    fail = false;
    await pager.retry();
    expect(pager.page?.rows, rows);
    expect(pager.page?.nextOffset, isNull);
    expect(offsets, [0, 2, 0, 0, 2]);
  });

  test(
    'same-scope refresh keeps rows, viewport and totals until all pages are ready',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<int>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(() {
        pager.dispose();
        access.dispose();
      });
      const original = LedgerExplorerPage(
        rows: [1, 2],
        nextOffset: 2,
        totals: (positive: 10, negative: 0),
      );
      await pager.start(
        (_) async => throw StateError('no read'),
        scope: 'account/filter',
        restored: original,
      );
      final viewport = pager.viewportRevision;
      final offsets = <int>[];
      final pending = Completer<LedgerExplorerPage<int>>();
      final refresh = pager.start((offset) async {
        offsets.add(offset);
        if (offset == 0) {
          return const LedgerExplorerPage(
            rows: [7],
            nextOffset: 3,
            totals: (positive: 13, negative: -3),
          );
        }
        return pending.future;
      }, scope: 'account/filter');
      await Future<void>.delayed(Duration.zero);
      expect(pager.loading, isTrue);
      expect(pager.page, same(original));
      expect(pager.viewportRevision, same(viewport));
      expect(offsets, [0, 3]);
      pending.complete(const LedgerExplorerPage(rows: [8], nextOffset: null));
      await refresh;
      expect(pager.page?.rows, [7, 8]);
      expect(pager.page?.totals, (positive: 13, negative: -3));
      await pager.start(
        (_) async => throw StateError('failed'),
        scope: 'account/filter',
      );
      expect(pager.page?.rows, [7, 8]);
      expect(pager.error, isA<StateError>());
      final changed = pager.start(
        (_) async => throw StateError('different scope'),
        scope: 'account/new filter',
      );
      expect(pager.page, isNull);
      expect(pager.viewportRevision, isNot(same(viewport)));
      await changed;
    },
  );

  test(
    'pagination retries the same offset and keeps complete totals',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<int>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(() {
        pager.dispose();
        access.dispose();
      });
      final offsets = <int>[];
      final retry = Completer<LedgerExplorerPage<int>>();
      await pager.start((offset) async {
        offsets.add(offset);
        if (offset == 0) {
          return const LedgerExplorerPage(
            rows: [1],
            nextOffset: 7,
            totals: (positive: 100, negative: -40),
          );
        }
        if (offsets.length == 2) throw StateError('read failed');
        return retry.future;
      });
      await pager.loadMore();
      expect(pager.appendError, isA<StateError>());
      expect(pager.page?.rows, [1]);
      final request = pager.loadMore();
      expect(pager.loadMore(), same(request));
      retry.complete(const LedgerExplorerPage(rows: [8], nextOffset: null));
      await request;
      expect(offsets, [0, 7, 7]);
      expect(pager.appendError, isNull);
      expect(pager.page?.rows, [1, 8]);
      expect(pager.page?.totals, (positive: 100, negative: -40));
    },
  );

  test(
    'restored pages skip the first read and stale responses cannot publish',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<int>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(() {
        pager.dispose();
        access.dispose();
      });
      final append = Completer<LedgerExplorerPage<int>>();
      const overview = LedgerExplorerPage(rows: [1, 2], nextOffset: 8);
      await pager.start((offset) {
        expect(offset, 8);
        return append.future;
      }, restored: overview);
      expect(pager.page, same(overview));
      final stale = pager.loadMore();
      final current = Completer<LedgerExplorerPage<int>>();
      final first = pager.start((_) => current.future);
      append.complete(const LedgerExplorerPage(rows: [99], nextOffset: null));
      await stale;
      expect(pager.page, isNull);
      expect(pager.loading, isTrue);
      access.value = false;
      current.complete(const LedgerExplorerPage(rows: [3], nextOffset: null));
      await first;
      expect(pager.page, isNull);
      expect(pager.loading, isFalse);
    },
  );

  test(
    'returning to an overview restores its page and viewport identity',
    () async {
      final access = ValueNotifier(true);
      final pager = ControllerLedgerPagination<int>(
        canRead: () => access.value,
        accessChanges: access,
      );
      addTearDown(access.dispose);
      addTearDown(pager.dispose);
      await pager.start(
        (offset) async => offset == 0
            ? const LedgerExplorerPage(rows: [1, 2], nextOffset: 2)
            : const LedgerExplorerPage(rows: [3, 4], nextOffset: null),
        scope: 'overview',
      );
      await pager.loadMore();
      final overview = pager.page;
      final navigation = pager.navigationState;
      await pager.start(
        (_) async => const LedgerExplorerPage(rows: [9], nextOffset: null),
        scope: 'details',
      );
      expect(pager.viewportRevision, isNot(same(navigation.viewport)));
      await pager.start(
        (_) async => fail('restoring an overview must not read its first page'),
        scope: 'overview',
        restored: overview,
        restoredNavigation: navigation,
      );
      expect(pager.page?.rows, [1, 2, 3, 4]);
      expect(pager.viewportRevision, same(navigation.viewport));
      expect(pager.navigationState.requestedMore, isTrue);
    },
  );
}
