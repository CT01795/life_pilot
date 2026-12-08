import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';

void main() {
  for (final points in [false, true]) {
    testWidgets('category sync does not issue a second selection ($points)', (
      tester,
    ) async {
      final selections = <AccountCategory>[];
      Future<void> show(AccountCategory category) => tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            bottomNavigationBar: WidgetsLedgerAccountCategoryBar(
              category: category,
              points: points,
              onChanged: selections.add,
            ),
          ),
        ),
      );
      final loc = lookupAppLocalizations(const Locale('en'));
      int tab() => tester.widget<TabBar>(find.byType(TabBar)).controller!.index;
      await show(AccountCategory.personal);
      expect(tab(), 0);
      await show(AccountCategory.project);
      await tester.pumpAndSettle();
      expect(tab(), 1);
      expect(selections, isEmpty);
      await tester.tap(find.text(loc.accountPersonal));
      await tester.pumpAndSettle();
      expect(selections, [AccountCategory.personal]);
    });
  }
}
