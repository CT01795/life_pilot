import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';

void main() {
  testWidgets(
    'ledger rows are built near the viewport and retain page action',
    (tester) async {
      final built = <int>{};
      var pageRequests = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CustomScrollView(
              controller: scroll,
              slivers: [
                buildLedgerRecordSliver(
                  recordCount: 300,
                  footer: LedgerAccountFooter.more,
                  onLoadMore: () => pageRequests++,
                  recordBuilder: (_, index) {
                    built.add(index);
                    return SizedBox(height: 40, child: Text('record $index'));
                  },
                ),
              ],
            ),
          ),
        ),
      );
      expect(built, contains(0));
      expect(built.length, lessThan(50));
      expect(built, isNot(contains(299)));

      await tester.scrollUntilVisible(
        find.text(loc.clickHereToSeeMore),
        350,
        maxScrolls: 40,
      );
      await tester.tap(find.text(loc.clickHereToSeeMore));
      expect(built, contains(299));
      expect(pageRequests, 1);
    },
  );
}
