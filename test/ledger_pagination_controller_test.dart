import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';

void main() {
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
}
