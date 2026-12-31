import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_page_footer.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

void main() {
  for (final overview in [true, false]) {
    testWidgets(
      'next-page feedback keeps rows and scroll (overview: $overview)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 540));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final access = ChangeNotifier();
        final pager = ControllerLedgerPagination<int>(
          canRead: () => true,
          accessChanges: access,
        );
        addTearDown(() {
          pager.dispose();
          access.dispose();
        });
        final loc = lookupAppLocalizations(const Locale('en'));
        final firstRows = List.generate(24, (i) => i);
        final requestedOffsets = <int>[];
        final append = <Completer<LedgerExplorerPage<int>>>[];
        var buttonRequests = 0;
        await pager.start((offset) {
          requestedOffsets.add(offset);
          if (offset == 0) {
            return Future.value(
              LedgerExplorerPage(
                rows: firstRows,
                nextOffset: 24,
                totals: (positive: 100, negative: 12),
              ),
            );
          }
          final result = Completer<LedgerExplorerPage<int>>();
          append.add(result);
          return result.future;
        }, scope: 'same account and filters');

        await tester.pumpWidget(
          MaterialApp(
            theme: overview ? ThemeData.light() : ThemeData.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ListenableBuilder(
                listenable: pager,
                builder: (context, _) {
                  final rows = pager.page!.rows;
                  Widget row(int index) =>
                      SizedBox(height: 40, child: Text('Row ${rows[index]}'));
                  void next() {
                    buttonRequests++;
                    unawaited(pager.loadMore());
                  }

                  return overview
                      ? WidgetsLedgerAccountOverview(
                          search: const SizedBox.shrink(),
                          loading: false,
                          failed: false,
                          onRetry: () =>
                              fail('Append must not use first-page retry'),
                          itemCount: rows.length,
                          itemBuilder: (_, i) => row(i),
                          footer: pager.accountFooter,
                          onLoadMore: next,
                        )
                      : CustomScrollView(
                          slivers: [
                            WidgetsLedgerRecordSliver(
                              recordCount: rows.length,
                              recordIdAt: (i) => '${rows[i]}',
                              groupAt: (_) => (day: null, reserved: false),
                              recordBuilder: (_, i, _, _) => row(i),
                              footer: pager.accountFooter,
                              onLoadMore: next,
                            ),
                          ],
                        );
                },
              ),
            ),
          ),
        );
        final footer = find.byType(WidgetsLedgerPageFooter);
        final button = find.descendant(
          of: footer,
          matching: find.byType(OutlinedButton),
        );
        await tester.scrollUntilVisible(button, 220);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        final offset = position.pixels;
        final buttonRect = tester.getRect(button);

        await tester.tap(button);
        await tester.tap(button); // Two taps before the loading frame.
        expect(buttonRequests, 1);
        await tester.pump();
        expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.getRect(button), buttonRect);
        await tester.tap(button);
        expect(buttonRequests, 1);

        append.single.completeError(StateError('Synthetic append failure'));
        await tester.pumpAndSettle();
        expect(position.pixels, offset);
        expect(tester.getRect(button), buttonRect);
        expect(find.text('Row 23'), findsOneWidget);
        expect(find.text(loc.ledgerNextPageFailed), findsOneWidget);
        expect(
          tester
              .widget<OutlinedButton>(button)
              .style!
              .backgroundColor!
              .resolve({}),
          DashboardNotebookTone.honey.paperTint(tester.element(button)),
        );
        expect(pager.page!.rows, firstRows);

        await tester.tap(find.text(loc.retry));
        await tester.pump();
        expect(position.pixels, offset);
        expect(requestedOffsets, [0, 24, 24]);
        append.last.complete(
          const LedgerExplorerPage(rows: [24], nextOffset: null),
        );
        await tester.pumpAndSettle();
        expect(position.pixels, offset);
        expect(pager.page!.rows, [...firstRows, 24]);
        expect(pager.page!.totals, (positive: 100, negative: 12));
        expect(find.text(loc.noMoreData), findsOneWidget);
        expect(button, findsNothing);
      },
    );
  }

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
