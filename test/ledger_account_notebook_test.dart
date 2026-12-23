import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';

Widget _app(Widget child) => MaterialApp(
  theme: ThemeData.dark(),
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  testWidgets('account card separates navigation from its permitted actions', (
    tester,
  ) async {
    var opened = 0;
    var photos = 0;
    var edits = 0;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: Center(
              child: SizedBox(
                width: 280,
                child: SingleChildScrollView(
                  child: WidgetsLedgerAccountCard(
                    title: 'Household account',
                    shared: true,
                    unit: 'TWD',
                    image: const SizedBox.square(dimension: 64),
                    totals: const Text('123,456.78 TWD'),
                    onOpen: () => opened++,
                    onChangeImage: () async => photos++,
                    actions: [
                      ListTile(title: Text(loc.edit), onTap: () => edits++),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text(loc.ledgerSharedAccount), findsOneWidget);
    expect(find.text('TWD'), findsOneWidget);
    expect(find.text('123,456.78 TWD'), findsOneWidget);
    expect(find.text(loc.edit), findsNothing);
    await tester.tap(find.text('Household account'));
      await tester.ensureVisible(find.text(loc.moreActions));
    await tester.tap(find.text(loc.moreActions));
    await tester.pump();
    await tester.ensureVisible(find.text(loc.changeAccountImage));
    await tester.tap(find.text(loc.changeAccountImage));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(loc.edit));
    await tester.tap(find.text(loc.edit));
    expect((opened, photos, edits), (1, 1, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'account overview distinguishes empty, no match and failed reads',
    (tester) async {
      final search = TextEditingController();
      addTearDown(search.dispose);
      var retries = 0;
      var clears = 0;
      Future<void> pump({
        bool searching = false,
        bool failed = false,
        bool hasShared = false,
      }) => tester.pumpWidget(
        _app(
          WidgetsLedgerAccountOverview(
            search: WidgetsAccountSearchField(
              controller: search,
              hintText: loc.accountName,
              onChanged: (_) {},
              onClear: () => clears++,
            ),
            searching: searching,
            loading: false,
            failed: failed,
            onRetry: () => retries++,
            hasOwnAccounts: false,
            itemCount: hasShared ? 1 : 0,
            itemBuilder: (_, _) => const Text('Received account'),
          ),
        ),
      );
      await pump(hasShared: true);
      expect(find.text('Received account'), findsOneWidget);
      expect(find.text(loc.ledgerAccountOverviewEmpty), findsOneWidget);
      search.text = 'Missing';
      await pump(searching: true);
      expect(find.text(loc.ledgerAccountSearchEmpty), findsOneWidget);
      expect(find.text(loc.ledgerAccountOverviewEmpty), findsNothing);
      await tester.tap(find.byTooltip(loc.clear));
      expect(clears, 1);
      await pump(searching: true, failed: true);
      expect(find.text(loc.ledgerAccountSearchEmpty), findsNothing);
      await tester.tap(find.text(loc.retry));
      expect(retries, 1);
    },
  );
}
