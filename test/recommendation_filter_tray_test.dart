import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/event/widgets_recommendation_filter_tray.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'free, venue and age are directly available in the search panel',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final loc = lookupAppLocalizations(const Locale('en'));
      RecommendationQuickFilters filters = noRecommendationQuickFilters;
      var changes = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) => WidgetsRecommendationFilterTray(
                filters: filters,
                onToggle: (filter) => setState(() {
                  filters = filters.toggle(filter);
                  changes++;
                }),
                onAgeSelected: (age) => setState(() {
                  filters = filters.withAge(age);
                  changes++;
                }),
              ),
            ),
          ),
        ),
      );
      expect(find.text(loc.free), findsOneWidget);
      expect(find.text(loc.indoor), findsOneWidget);
      expect(find.text(loc.outdoor), findsOneWidget);
      expect(changes, 0);
      await tester.tap(find.text(loc.free));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.recommendationChooseAge));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is CheckedPopupMenuItem<RecommendationAgeBand> &&
              widget.value == RecommendationAgeBand.preschool,
        ),
      );
      await tester.pumpAndSettle();
      expect(changes, 2);
      expect(find.text(loc.recommendationUnmarkedFilterHint), findsOneWidget);
      await tester.tap(find.text(loc.recommendationAgeRange(4, 6)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is CheckedPopupMenuItem<RecommendationAgeBand> &&
              widget.value == RecommendationAgeBand.any,
        ),
      );
      await tester.pumpAndSettle();
      expect(filters.age, RecommendationAgeBand.any);
      expect(filters.freeOnly, isTrue);
      expect(changes, 3);
      expect(tester.takeException(), isNull);
    },
  );
}
