import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/model_linked_ledger_picker_account.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';

void main() {
  final picker = find.byKey(
    const ValueKey('linked-ledger-picker'),
    skipOffstage: false,
  );
  testWidgets('invalidating scope closes picker and nested account form only', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final nav = GlobalKey<NavigatorState>();
    final loc = lookupAppLocalizations(const Locale('en'));
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final account = await showLinkedLedgerPicker<String>(
                  context,
                  points: false,
                  load: (_, _, _, _) async => ['Private account'],
                  create: (draft) async => fail('should not create an account'),
                  idOf: (row) => row,
                  detailsOf: (row) => LinkedLedgerPickerAccount(
                    name: row,
                    category: 'personal',
                  ),
                  scope: (changes: active, isCurrent: () => active.value),
                );
                expect(account, isNull);
                finished = true;
              },
              child: const Text('Open picker'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.accountNew));
    await tester.pumpAndSettle();
    expect(picker, findsOneWidget);
    expect(find.byType(AlertDialog, skipOffstage: false), findsOneWidget);
    nav.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Sign in'))),
    );
    await tester.pumpAndSettle();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(picker, findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
    expect(finished, isTrue);
  });

  testWidgets('category and search scope reject a late older account list', (
    tester,
  ) async {
    final old = Completer<List<String>>();
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final calls = <(AccountCategory, String)>[];
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open picker'),
              onPressed: () async {
                selected = await showLinkedLedgerPicker<String>(
                  context,
                  points: true,
                  load: (category, search, offset, limit) {
                    calls.add((category, search));
                    return category == AccountCategory.personal
                        ? old.future
                        : Future.value([
                            search.isEmpty ? 'team account' : 'filtered team',
                          ]);
                  },
                  create: (draft) async => draft.name,
                  idOf: (row) => row,
                  detailsOf: (row) =>
                      LinkedLedgerPickerAccount(name: row, category: 'project'),
                  scope: (changes: active, isCurrent: () => active.value),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final locale = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(locale.pointGroup));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'filter');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    old.complete(['stale personal account']);
    await tester.pumpAndSettle();
    expect(find.text('stale personal account'), findsNothing);
    expect(calls, [
      (AccountCategory.personal, ''),
      (AccountCategory.project, ''),
      (AccountCategory.project, 'filter'),
    ]);
    await tester.tap(
      find.byKey(const ValueKey(('linked-ledger-account', 'filtered team'))),
    );
    await tester.pumpAndSettle();
    expect(selected, 'filtered team');
  });

  testWidgets(
    'narrow picker distinguishes empty, no matches and failed reads',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      final calls = <(AccountCategory, String, int, int)>[];
      int attempts = 0;
      String? selected;
      await tester.pumpWidget(
        _host((context) async {
          selected = await showLinkedLedgerPicker<String>(
            context,
            points: false,
            load: (category, search, offset, limit) async {
              calls.add((category, search, offset, limit));
              if (search != 'trip') return [];
              if (attempts++ == 0) throw StateError('first page failed');
              return ['Trip wallet'];
            },
            create: (_) async => fail('should not create an account'),
            idOf: (row) => row,
            detailsOf: (row) => LinkedLedgerPickerAccount(
              name: row,
              category: 'personal',
              currency: 'JPY',
              isShared: true,
            ),
            scope: (changes: active, isCurrent: () => active.value),
          );
        }, textScale: 1.5),
      );
      await tester.tap(find.text('Open picker'));
      await tester.pumpAndSettle();
      expect(find.text(loc.ledgerAccountOverviewEmpty), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      await tester.ensureVisible(search);
      await tester.enterText(search, 'no match');
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(find.text(loc.ledgerAccountSearchEmpty), findsOneWidget);
      expect(find.text(loc.ledgerAccountOverviewEmpty), findsNothing);
      await tester.enterText(search, ' trip ');
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(find.text(loc.accountListLoadFailed), findsOneWidget);
      expect(find.text(loc.ledgerAccountSearchEmpty), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final retry = find.widgetWithText(TextButton, loc.retry);
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      final tile = find.byKey(
        const ValueKey(('linked-ledger-account', 'Trip wallet')),
      );
      expect(
        find.descendant(of: tile, matching: find.text(loc.accountPersonal)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('JPY')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text(loc.ledgerSharedAccount)),
        findsOneWidget,
      );
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(selected, 'Trip wallet');
      expect(calls, [
        (AccountCategory.personal, '', 0, 21),
        (AccountCategory.personal, 'no match', 0, 21),
        (AccountCategory.personal, 'trip', 0, 21),
        (AccountCategory.personal, 'trip', 0, 21),
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('append failure retains rows and retries only the same offset', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final loc = lookupAppLocalizations(const Locale('en'));
    final calls = <(AccountCategory, String, int, int)>[];
    var failed = false;
    String? selected;
    await tester.pumpWidget(
      _host((context) async {
        selected = await showLinkedLedgerPicker<String>(
          context,
          points: true,
          load: (category, search, offset, limit) async {
            calls.add((category, search, offset, limit));
            if (offset == 0) return [for (var i = 0; i < 21; i++) 'Account $i'];
            if (!failed) {
              failed = true;
              throw StateError('next page failed');
            }
            return ['Account 20'];
          },
          create: (_) async => fail('should not create an account'),
          idOf: (row) => row,
          detailsOf: (row) =>
              LinkedLedgerPickerAccount(name: row, category: 'personal'),
          scope: (changes: active, isCurrent: () => active.value),
        );
      }),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    final viewport = find.byType(CustomScrollView);
    final scrollable = find
        .descendant(of: viewport, matching: find.byType(Scrollable))
        .first;
    final more = find.text(loc.clickHereToSeeMore);
    await tester.scrollUntilVisible(more, 240, scrollable: scrollable);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Account 19'), findsOneWidget);
    expect(find.text('Account 20'), findsNothing);
    expect(find.text(loc.accountListLoadFailed), findsOneWidget);
    final retry = find.text(loc.retry);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Account 19'), findsOneWidget);
    final account = find.byKey(
      const ValueKey(('linked-ledger-account', 'Account 20')),
    );
    await tester.ensureVisible(account);
    await tester.tap(account);
    await tester.pumpAndSettle();
    expect(selected, 'Account 20');
    expect(calls, [
      (AccountCategory.personal, '', 0, 21),
      (AccountCategory.personal, '', 20, 21),
      (AccountCategory.personal, '', 20, 21),
    ]);
  });
}

Widget _host(
  Future<void> Function(BuildContext) open, {
  double textScale = 1,
}) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => open(context),
        child: const Text('Open picker'),
      ),
    ),
  ),
);
