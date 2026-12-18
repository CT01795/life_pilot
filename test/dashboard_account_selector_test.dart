import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

void main() {
  Widget buildSelector({
    String? selectedAccountId,
    String? selectedAccountName,
    required DashboardAccountLoader loadAccounts,
    required Future<void> Function(DashboardAccountOption?) onChanged,
    RouteViewScope Function()? captureScope,
  }) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SizedBox(
        width: 280,
        child: DashboardAccountSelector(
          icon: Icons.account_balance_wallet,
          selectedAccountId: selectedAccountId,
          selectedAccountName: selectedAccountName,
          loadAccounts: loadAccounts,
          onChanged: onChanged,
          captureScope: captureScope,
          onOpenAccountPage: () {},
          accountPageLabel: 'Accounts',
        ),
      ),
    ),
  );

  testWidgets('search and next-page failures retry only the failed request', (
    tester,
  ) async {
    final calls = <(String, Object?)>[];
    final loc = lookupAppLocalizations(const Locale('en'));
    const first = DashboardAccountOption(
      id: 'first',
      name: 'First wallet',
      category: 'personal',
    );
    const next = DashboardAccountOption(
      id: 'second',
      name: 'Second wallet',
      category: 'personal',
    );
    var searchAttempts = 0, appendAttempts = 0;
    await tester.pumpWidget(
      buildSelector(
        loadAccounts: ({required search, cursor, selectedId}) async {
          calls.add((search, cursor?['id']));
          if (search.isEmpty) {
            return const DashboardAccountOptionPage(
              rows: [first],
              nextCursor: null,
            );
          }
          if (cursor != null) {
            if (++appendAttempts == 1) throw StateError('append');
            return const DashboardAccountOptionPage(
              rows: [next],
              nextCursor: null,
            );
          }
          if (++searchAttempts == 1) throw StateError('search');
          return const DashboardAccountOptionPage(
            rows: [first],
            nextCursor: {'id': 'cursor'},
          );
        },
        onChanged: (_) async {},
      ),
    );
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wallet');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text(loc.accountListLoadFailed), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(find.text('First wallet'), findsOneWidget);
    await tester.tap(find.text(loc.clickHereToSeeMore));
    await tester.pumpAndSettle();
    expect(find.text('First wallet'), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(find.text('Second wallet'), findsOneWidget);
    expect(calls, [
      ('', null),
      ('wallet', null),
      ('wallet', null),
      ('wallet', 'cursor'),
      ('wallet', 'cursor'),
    ]);
  });

  testWidgets(
    'old account reads cannot reopen a picker after the scope changes',
    (tester) async {
      final revision = ValueNotifier(0);
      addTearDown(revision.dispose);
      final late = Completer<DashboardAccountOptionPage>();
      const old = DashboardAccountOption(
        id: 'a',
        name: 'Old wallet',
        category: 'personal',
      );
      const current = DashboardAccountOption(
        id: 'b',
        name: 'New wallet',
        category: 'personal',
      );
      final selected = <String?>[];
      RouteViewScope capture() {
        final start = revision.value;
        return (changes: revision, isCurrent: () => revision.value == start);
      }

      await tester.pumpWidget(
        buildSelector(
          captureScope: capture,
          loadAccounts: ({required search, cursor, selectedId}) =>
              revision.value == 0
              ? late.future
              : Future.value(
                  const DashboardAccountOptionPage(
                    rows: [current],
                    nextCursor: null,
                  ),
                ),
          onChanged: (row) async {
            selected.add(row?.id);
          },
        ),
      );
      await tester.tap(find.byType(ActionChip));
      await tester.pump();
      revision.value++;
      await tester.pump();
      await tester.tap(find.byType(ActionChip));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      late.complete(
        const DashboardAccountOptionPage(rows: [old], nextCursor: null),
      );
      await tester.pump();
      expect(find.text('Old wallet'), findsNothing);
      expect(find.text('New wallet'), findsOneWidget);
      revision.value++;
      await tester.pumpAndSettle();
      expect(find.text('New wallet'), findsNothing);
      expect(selected, isEmpty);
    },
  );

  testWidgets('quick entry only uses an explicit one-time choice', (
    tester,
  ) async {
    final choices = <DashboardAccountOption?>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => choices.add(
                await pickDashboardAccountForEntry(
                  context,
                  scope: (
                    changes: const AlwaysStoppedAnimation(true),
                    isCurrent: () => true,
                  ),
                  loadAccounts: ({required search, cursor, selectedId}) async =>
                      const DashboardAccountOptionPage(
                        rows: [
                          DashboardAccountOption(
                            id: 'trip',
                            name: 'Trip wallet',
                            category: 'project',
                          ),
                        ],
                        nextCursor: null,
                      ),
                ),
              ),
              child: const Text('Quick entry'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Quick entry'));
    await tester.pumpAndSettle();
    expect(choices, isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(choices, [null]);
    await tester.tap(find.text('Quick entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trip wallet'));
    await tester.pumpAndSettle();
    expect(choices.last?.id, 'trip');
  });

  testWidgets('returns the selected account', (tester) async {
    DashboardAccountOption? selected;
    await tester.pumpWidget(
      buildSelector(
        loadAccounts: ({required search, cursor, selectedId}) async =>
            const DashboardAccountOptionPage(
              rows: [
                DashboardAccountOption(
                  id: 'trip-id',
                  name: 'Trip wallet',
                  category: 'project',
                ),
              ],
              nextCursor: null,
            ),
        onChanged: (value) async => selected = value,
      ),
    );

    await tester.tap(find.byType(ActionChip));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Journey'), findsOneWidget);

    await tester.tap(find.text('Trip wallet'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(selected?.id, 'trip-id');
    expect(selected?.name, 'Trip wallet');
    expect(tester.takeException(), isNull);
  });

  testWidgets('distinguishes clearing from cancelling the dialog', (
    tester,
  ) async {
    var callbackCount = 0;
    const existing = DashboardAccountOption(
      id: 'existing-id',
      name: 'Existing account',
      category: 'personal',
    );
    DashboardAccountOption? selected = existing;
    await tester.pumpWidget(
      buildSelector(
        selectedAccountId: existing.id,
        selectedAccountName: existing.name,
        loadAccounts: ({required search, cursor, selectedId}) async =>
            const DashboardAccountOptionPage(
              rows: [existing],
              nextCursor: null,
            ),
        onChanged: (value) async {
          callbackCount++;
          selected = value;
        },
      ),
    );

    await tester.tap(find.byType(ActionChip));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Clear'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(callbackCount, 1);
    expect(selected, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('passes selected id, cursor and search to the page loader', (
    tester,
  ) async {
    final requests =
        <({String search, Map<String, dynamic>? cursor, String? selectedId})>[];
    await tester.pumpWidget(
      buildSelector(
        selectedAccountId: 'selected-id',
        selectedAccountName: 'Selected account',
        loadAccounts: ({required search, cursor, selectedId}) async {
          requests.add((
            search: search,
            cursor: cursor,
            selectedId: selectedId,
          ));
          if (search.isNotEmpty) {
            return const DashboardAccountOptionPage(
              rows: [
                DashboardAccountOption(
                  id: 'search-id',
                  name: 'Search result',
                  category: 'personal',
                ),
              ],
              nextCursor: null,
            );
          }
          if (cursor != null) {
            return const DashboardAccountOptionPage(
              rows: [
                DashboardAccountOption(
                  id: 'second-id',
                  name: 'Second account',
                  category: 'project',
                ),
              ],
              nextCursor: null,
            );
          }
          return const DashboardAccountOptionPage(
            rows: [
              DashboardAccountOption(
                id: 'first-id',
                name: 'First account',
                category: 'personal',
              ),
            ],
            nextCursor: {'id': 'next'},
          );
        },
        onChanged: (_) async {},
      ),
    );

    await tester.tap(find.byType(ActionChip));
    await tester.pump(const Duration(milliseconds: 400));
    expect(requests.single.selectedId, 'selected-id');

    final loadMore = find.descendant(
      of: find.byType(WidgetsLoadMore),
      matching: find.byType(TextButton),
    );
    tester.widget<TextButton>(loadMore).onPressed!();
    await tester.pump();
    await tester.pump();
    expect(requests[1].cursor, {'id': 'next'});
    expect(find.text('Second account'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'needle');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pump();
    expect(requests.last.search, 'needle');
    expect(requests.last.cursor, isNull);
    expect(requests.last.selectedId, 'selected-id');
    expect(find.text('Search result'), findsOneWidget);
    expect(find.text('First account'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
