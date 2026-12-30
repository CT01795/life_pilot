import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets('currency picker closes without writing when its scope ends', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    var writes = 0;
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: LedgerCurrencyActionButton(
            accountName: 'Travel wallet',
            currentCurrency: 'TWD',
            scope: (changes: active, isCurrent: () => active.value),
            save: (_) async {
              writes++;
              return true;
            },
            refresh: () async {},
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip(loc.accountSwitchCurrency));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'jpy');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'JPY'));
    await tester.pumpAndSettle();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(writes, 0);
  });

  testWidgets('currency refresh can retry without repeating the write', (
    tester,
  ) async {
    var writes = 0;
    var reads = 0;
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: LedgerCurrencyActionButton(
            accountName: 'Travel wallet',
            currentCurrency: 'TWD',
            scope: (
              changes: const AlwaysStoppedAnimation(true),
              isCurrent: () => true,
            ),
            save: (currency) async {
              expect(currency, 'JPY');
              writes++;
              return true;
            },
            refresh: () async {
              if (++reads == 1) throw StateError('Read failed');
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip(loc.accountSwitchCurrency));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, loc.confirm);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    expect(find.text('Travel wallet'), findsOneWidget);
    expect(find.text(loc.ledgerAccountCurrencyHistory), findsOneWidget);
    expect(find.text(loc.ledgerAccountMainCurrency), findsOneWidget);
    expect(find.text(loc.ledgerNewMainCurrency), findsOneWidget);
    expect(
      tester.widget<ListTile>(find.widgetWithText(ListTile, 'TWD')).selected,
      isTrue,
    );
    final search = find.byType(TextField);
    await tester.enterText(search, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text(loc.ledgerCurrencyNoMatches), findsOneWidget);
    await tester.enterText(search, ' jpy ');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    final option = find.widgetWithText(ListTile, 'JPY');
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(option).selected, isTrue);
    expect(find.text('JPY'), findsNWidgets(2));
    expect(writes, 0);
    await tester.tap(find.widgetWithText(TextButton, loc.cancel));
    await tester.pumpAndSettle();
    expect(writes, 0);
    await tester.tap(find.byTooltip(loc.accountSwitchCurrency));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(search, 'jpy');
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(reads, 1);
    expect(find.text(loc.ledgerCurrencyRefreshFailed), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, loc.retry));
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(reads, 2);
  });
}
