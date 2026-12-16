import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_card.dart';

void main() {
  for (final points in [false, true]) {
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
