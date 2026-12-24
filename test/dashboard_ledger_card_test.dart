import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_card.dart';

void main() {
  testWidgets(
    'first-read error keeps the card without a false zero or actions',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      var retries = 0;
      Widget app({required bool loaded}) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DashboardLedgerCard(
            points: false,
            state: (
              accountId: null,
              currency: '',
              today: loaded ? 0 : null,
              total: null,
              summaryRevision: null,
              summary: (loading: false, failed: !loaded),
              preview: (loading: false, failed: false),
              rows: const [],
            ),
            isExpanded: true,
            onExpansionChanged: (_) {},
            selector: const Text('Account selector'),
            onQuickAdd: () =>
                fail('account actions are not available before loading'),
            onOpen: () =>
                fail('account actions are not available before loading'),
            onRetrySummary: () async {
              retries++;
            },
            onRetryPreview: () async => fail('only the summary failed'),
          ),
        ),
      );
      await tester.pumpWidget(app(loaded: false));
      expect(find.byType(DashboardLedgerCard), findsOneWidget);
      expect(find.text(loc.accountRecords), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.text('Account selector'), findsNothing);
      expect(find.byTooltip(loc.addAccountingDetail), findsNothing);
      expect(find.text(loc.clickHereToSeeMore), findsNothing);
      expect(find.text(loc.selectAccount), findsNothing);
      await tester.tap(find.text(loc.retry));
      expect(retries, 1);

      await tester.pumpWidget(app(loaded: true));
      expect(find.text(loc.selectAccount), findsOneWidget);
      expect(find.text('Account selector'), findsOneWidget);
      expect(find.byTooltip(loc.addAccountingDetail), findsOneWidget);
      expect(find.text(loc.retry), findsNothing);
    },
  );

  for (final points in [false, true]) {
    testWidgets(
      'a paused details action stays visible but disabled (points=$points)',
      (tester) async {
        final loc = lookupAppLocalizations(const Locale('en'));
        var opens = 0;
        Widget app({required bool switching}) => MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DashboardLedgerCard(
              points: points,
              state: (
                accountId: 'account',
                currency: points ? '' : 'TWD',
                today: 0,
                total: 0,
                summaryRevision: null,
                summary: (loading: false, failed: false),
                preview: (loading: false, failed: false),
                rows: const [],
              ),
              isExpanded: true,
              onExpansionChanged: (_) {},
              selector: const SizedBox.shrink(),
              onQuickAdd: null,
              onOpen: switching ? null : () => opens++,
              onRetrySummary: () async {},
              onRetryPreview: () async {},
            ),
          ),
        );
        await tester.pumpWidget(app(switching: true));
        final button = find.widgetWithText(TextButton, loc.clickHereToSeeMore);
        expect(tester.widget<TextButton>(button).onPressed, isNull);
        await tester.pumpWidget(app(switching: false));
        await tester.tap(button);
        expect(opens, 1);
      },
    );

    testWidgets('preview failure does not replace totals (points=$points)', (
      tester,
    ) async {
      var summaryRetries = 0;
      var previewRetries = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DashboardLedgerCard(
              points: points,
              state: (
                accountId: 'account',
                currency: points ? '' : 'TWD',
                today: 50,
                total: 100,
                summaryRevision: null,
                summary: (loading: false, failed: false),
                preview: (loading: false, failed: true),
                rows: const [
                  (description: 'Retained record', group: null, value: 10),
                ],
              ),
              isExpanded: true,
              onExpansionChanged: (_) {},
              selector: const SizedBox.shrink(),
              onQuickAdd: null,
              onOpen: () {},
              onRetrySummary: () async {
                summaryRetries++;
              },
              onRetryPreview: () async {
                previewRetries++;
              },
              totals: const Text('Retained totals'),
            ),
          ),
        ),
      );
      expect(find.text('Retained totals'), findsOneWidget);
      expect(find.text('Retained record'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(previewRetries, 1);
      expect(summaryRetries, 0);
    });
  }
}
