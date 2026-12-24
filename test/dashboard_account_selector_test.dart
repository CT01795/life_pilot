import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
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
    LedgerKind? selectedSharedKind,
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
          selectedSharedKind: selectedSharedKind,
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
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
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
    expect(find.text(loc.dashboardAccountOneEntry), findsOneWidget);
    expect(find.text(loc.dashboardAccountInUse), findsNothing);
    expect(find.text(loc.dashboardAccountClearSelection), findsNothing);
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
    final loc = lookupAppLocalizations(const Locale('en'));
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
    expect(find.text(loc.dashboardAccountInUse), findsOneWidget);
    expect(find.text(loc.dashboardAccountClearHint), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(callbackCount, 0);
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.dashboardAccountClearSelection));
    await tester.pumpAndSettle();

    expect(callbackCount, 1);
    expect(selected, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('current marker includes account source, not just the ID', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      buildSelector(
        selectedAccountId: 'same',
        selectedAccountName: 'Shared trip',
        selectedSharedKind: LedgerKind.accounting,
        loadAccounts: ({required search, cursor, selectedId}) async =>
            const DashboardAccountOptionPage(
              rows: [
                DashboardAccountOption(
                  id: 'same',
                  name: 'Own trip',
                  category: 'project',
                ),
                DashboardAccountOption(
                  id: 'same',
                  name: 'Shared trip',
                  category: '',
                  sharedKind: LedgerKind.accounting,
                ),
              ],
              nextCursor: null,
            ),
        onChanged: (_) async {},
      ),
    );
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    final shared = find.byKey(
      const ValueKey('dashboard-account-option:accounting:same'),
    );
    final own = find.byKey(const ValueKey('dashboard-account-option:own:same'));
    expect(
      find.descendant(
        of: shared,
        matching: find.text(loc.dashboardAccountInUse),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: own, matching: find.text(loc.dashboardAccountInUse)),
      findsNothing,
    );
    expect(
      find.descendant(of: shared, matching: find.text(loc.ledgerSharedAccount)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: shared, matching: find.text(loc.accountPersonal)),
      findsNothing,
    );
  });

  testWidgets('failed write keeps the previously committed account marked', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final save = Completer<void>();
    var saving = false;
    await tester.pumpWidget(
      buildSelector(
        selectedAccountId: 'old',
        selectedAccountName: 'Old account',
        loadAccounts: ({required search, cursor, selectedId}) async =>
            const DashboardAccountOptionPage(
              rows: [
                DashboardAccountOption(
                  id: 'old',
                  name: 'Old account',
                  category: 'personal',
                ),
                DashboardAccountOption(
                  id: 'new',
                  name: 'New account',
                  category: 'personal',
                ),
              ],
              nextCursor: null,
            ),
        onChanged: (_) {
          saving = true;
          return save.future;
        },
      ),
    );
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(saving, isTrue);
    final chip = find.widgetWithText(ActionChip, 'Old account');
    expect(tester.widget<ActionChip>(chip).onPressed, isNull);
    expect(find.widgetWithText(ActionChip, 'New account'), findsNothing);
    save.completeError(StateError('save failed'));
    await tester.pumpAndSettle();
    expect(find.text(loc.dashboardSettingSaveFailed), findsOneWidget);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    final old = find.byKey(const ValueKey('dashboard-account-option:own:old'));
    expect(
      find.descendant(of: old, matching: find.text(loc.dashboardAccountInUse)),
      findsOneWidget,
    );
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
