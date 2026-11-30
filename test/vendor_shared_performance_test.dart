import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/model_content_performance.dart';
import 'package:life_pilot/event/model_content_performance_period.dart';
import 'package:life_pilot/event/page_content_performance.dart';
import 'package:life_pilot/event/service_content_performance.dart';
import 'package:life_pilot/event/widgets_content_performance_link.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'record_statistics_test.dart' show StatisticsTestAuth;

class _Performance extends ServiceContentPerformance {
  _Performance({this.unavailable = false});
  final bool unavailable;
  final calls = <(String, bool)>[];
  @override
  Future<ModelContentPerformance> read({
    required String owner,
    required bool attractions,
    required ContentPerformancePeriod period,
    String keyword = '',
    bool Function()? shouldContinue,
  }) async {
    calls.add((owner, attractions));
    if (unavailable) throw const VendorAnalyticsUnavailable();
    return ModelContentPerformance([
      {
        'id': attractions ? 'place' : 'event',
        'name': attractions ? 'My attraction' : 'My activity',
        'city': 'Taipei',
        'is_approved': attractions,
        'start_date': DateTime.now().toIso8601String(),
        'page_views': attractions ? 20 : 10,
        'card_clicks': attractions ? 3 : 2,
        'registration_clicks': 1,
        'saves': 2,
        'like_counts': 4,
        'dislike_counts': 1,
      },
    ]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'unavailable analytics shows the plan message instead of charts',
    (tester) async {
      final auth = StatisticsTestAuth();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerAuth>.value(
          value: auth,
          child: MaterialApp(
            locale: const Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PageContentPerformance(
              attractions: false,
              service: _Performance(unavailable: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('此方案不提供成效統計'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    },
  );

  for (final language in ['zh', 'en', 'ja', 'ko']) {
    for (final attractions in [false, true]) {
      testWidgets(
        '$language vendor link opens correct shared performance page ($attractions)',
        (tester) async {
          tester.view.physicalSize = const Size(320, 700);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final auth = StatisticsTestAuth();
          addTearDown(auth.dispose);
          final performance = _Performance();
          await tester.pumpWidget(
            ChangeNotifierProvider<ControllerAuth>.value(
              value: auth,
              child: MaterialApp(
                locale: Locale(language),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Wrap(
                    spacing: 12,
                    children: [
                      ContentPerformanceLink(
                        attractions: false,
                        service: performance,
                      ),
                      ContentPerformanceLink(
                        attractions: true,
                        service: performance,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final loc = AppLocalizations.of(
            tester.element(find.byType(Wrap).first),
          )!;
          expect(
            find.byTooltip(loc.personalActivityPerformanceHint),
            findsOneWidget,
          );
          expect(
            find.byTooltip(loc.personalAttractionPerformanceHint),
            findsOneWidget,
          );
          expect(
            performance.calls,
            isEmpty,
          ); // Statistics are lazy until tapped.
          await tester.tap(
            find.text(
              attractions ? loc.attractionPerformance : loc.activityPerformance,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<PageContentPerformance>(
                  find.byType(PageContentPerformance),
                )
                .attractions,
            attractions,
          );
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.byTooltip(
                attractions
                    ? loc.personalAttractionPerformanceHint
                    : loc.personalActivityPerformanceHint,
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(
                attractions
                    ? loc.personalAttractionPerformanceTitle
                    : loc.personalActivityPerformanceTitle,
              ),
            ),
            findsOneWidget,
          );
          final errorColor = Theme.of(
            tester.element(find.byType(PageContentPerformance)),
          ).colorScheme.error;
          for (final message in [
            loc.performanceHideZeroHint,
            loc.performancePeriodHint,
          ]) {
            final text = tester.widget<Text>(find.text(message));
            expect(text.style!.color, errorColor);
            expect(text.style!.fontWeight, FontWeight.w600);
          }
          expect(
            tester.getBottomLeft(find.text(loc.performanceHideZeroHint)).dy,
            lessThan(
              tester.getTopLeft(find.text(loc.performancePeriodHint)).dy,
            ),
          );
          expect(
            tester.getBottomLeft(find.text(loc.performancePeriodHint)).dy,
            lessThan(tester.getTopLeft(find.text(loc.performanceActive)).dy),
          );
          await tester.scrollUntilVisible(
            find.text(attractions ? 'My attraction' : 'My activity'),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          expect(
            find.text(attractions ? 'My attraction' : 'My activity'),
            findsOneWidget,
          );
          expect(performance.calls.single, ('one@example.com', attractions));
          expect(tester.takeException(), null);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
