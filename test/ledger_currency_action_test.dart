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
    expect(find.byType(SimpleDialog), findsOneWidget);
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(SimpleDialog, skipOffstage: false), findsNothing);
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
            scope: (
              changes: const AlwaysStoppedAnimation(true),
              isCurrent: () => true,
            ),
            save: (_) async {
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
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(writes, 0);
    await tester.tap(find.byTooltip(loc.accountSwitchCurrency));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(SimpleDialog),
            matching: find.byType(SimpleDialogOption),
          )
          .first,
    );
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
