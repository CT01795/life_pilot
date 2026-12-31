import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/public_event_refresh.dart';
import 'package:life_pilot/event/widgets_public_event_refresh_results.dart';
import 'package:life_pilot/event/widgets_recommendation_materials.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  Widget app(Widget child) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets(
    'shared review shows source and actual credit only for an import',
    (tester) async {
      const url = 'https://example.test/official-feed';
      Future<void> render(Map<String, dynamic> data) async {
        await tester.pumpWidget(
          app(
            WidgetsRecommendationMaterials(
              detail: RecommendationReportDetail.fromJson(data),
              checked: const {},
              onChanged: (_, _) {},
            ),
          ),
        );
      }

      await render({
        'import_source': url,
        'reuse_credit': 'Synthetic attribution',
        'acquisition_status': 'provisional_unverified',
      });
      expect(find.text(loc.recommendationReviewSource(url)), findsOneWidget);
      expect(
        find.text(loc.recommendationReviewCredit('Synthetic attribution')),
        findsOneWidget,
      );
      expect(
        find.text(
          loc.recommendationReviewAcquisition(
            loc.recommendationReviewAcquisitionProvisional,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text(loc.recommendationReviewSourceHint), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNWidgets(3));

      await render({'import_source': url, 'reuse_credit': null});
      expect(
        find.text(
          loc.recommendationReviewAcquisition(
            loc.recommendationReviewAcquisitionUnknown,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          loc.recommendationReviewCredit(loc.recommendationReviewCreditMissing),
        ),
        findsOneWidget,
      );
      await render({'import_source': null, 'reuse_credit': null});
      expect(find.text(loc.recommendationReviewSourceHint), findsNothing);
      await render({});
      expect(
        find.text(loc.recommendationReviewSourceUnavailable),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'result dialog distinguishes unknown read and closes on scope loss',
    (tester) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      const summary = PublicEventRefreshSummary(
        attempted: 2,
        successful: 1,
        failed: 1,
        sources: [
          PublicEventSourceResult(
            url: 'https://example.test/rejected',
            fetched: null,
            inserted: 0,
            duplicates: 0,
            rejected: 0,
            failed: true,
          ),
          PublicEventSourceResult(
            url: 'https://example.test/empty',
            fetched: 0,
            inserted: 0,
            duplicates: 0,
            rejected: 0,
            failed: false,
          ),
        ],
      );
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showPublicEventRefreshResults(context, (
                changes: active,
                isCurrent: () => active.value,
              ), summary),
              child: const Text('Open results'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open results'));
      await tester.pumpAndSettle();
      expect(find.text(loc.eventRefreshSourceReadFailed), findsOneWidget);
      expect(find.text(loc.eventRefreshSourceFetched('—')), findsOneWidget);
      expect(find.text(loc.eventRefreshSourceEmpty), findsOneWidget);
      expect(find.text(loc.eventRefreshSourceFetched('0')), findsOneWidget);
      active.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
