import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';

void main() {
  test(
    'account footer retries and only reports the end after paging',
    () async {
      final access = ChangeNotifier();
      final controller = ControllerLedgerPagination<int>(
        canRead: () => true,
        accessChanges: access,
      );
      addTearDown(() {
        controller.dispose();
        access.dispose();
      });
      await controller.start(
        (_) async => const LedgerExplorerPage(rows: [], nextOffset: null),
      );
      expect(controller.accountFooter, LedgerAccountFooter.hidden);
      await controller.start(
        (_) async => const LedgerExplorerPage(rows: [1], nextOffset: null),
      );
      expect(controller.accountFooter, LedgerAccountFooter.hidden);

      var fail = true;
      await controller.start((offset) async {
        if (offset == 0) {
          return const LedgerExplorerPage(rows: [1], nextOffset: 1);
        }
        if (fail) throw StateError('Temporary error');
        return const LedgerExplorerPage(rows: [2], nextOffset: null);
      }, scope: 'personal');
      expect(controller.accountFooter, LedgerAccountFooter.more);
      final append = controller.loadMore();
      expect(controller.accountFooter, LedgerAccountFooter.loading);
      await append;
      expect(controller.accountFooter, LedgerAccountFooter.retry);
      expect(controller.page?.rows, [1]);
      fail = false;
      await controller.loadMore();
      expect(controller.accountFooter, LedgerAccountFooter.exhausted);
      expect(controller.page?.rows, [1, 2]);

      await controller.start(
        (_) async => const LedgerExplorerPage(rows: [3], nextOffset: null),
        scope: 'project',
      );
      expect(controller.accountFooter, LedgerAccountFooter.hidden);
    },
  );
}
