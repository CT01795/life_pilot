import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/memory_trace/widgets_memory_search_panel.dart';

void main() {
  testWidgets('collapsed search still shows applied keywords and dates', (
    tester,
  ) async {
    final text = TextEditingController(text: 'museum');
    final changes = ValueNotifier(true);
    addTearDown(text.dispose);
    addTearDown(changes.dispose);
    var opens = 0;
    var clears = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WidgetsMemorySearchPanel(
            onToggle: () => opens++,
            onClear: () => clears++,
            maxFilterHeight: 320,
            selectedCities: const {'Taipei'},
            cities: const ['Taipei'],
            onSelectedCities: (_) {},
            state: MemorySearchPanel(
              visible: false,
              filter: SearchFilter(
                keywords: 'museum',
                startDate: DateTime(2025, 4, 12),
                endDate: DateTime(2025, 4, 18),
              ),
              text: text,
              captureDateScope: () => (changes: changes, isCurrent: () => true),
              changeKeywords: (_) {},
              submitKeywords: (_) {},
              removeTag: (_) {},
              updateStart: (_) {},
              updateEnd: (_) {},
              updateRange: (_, _) {},
            ),
          ),
        ),
      ),
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('museum'), findsOneWidget);
    expect(find.textContaining('Apr 12, 2025'), findsOneWidget);
    expect(find.textContaining('Apr 18, 2025'), findsOneWidget);
    expect(find.textContaining('Taipei'), findsOneWidget);
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(loc.recommendationSearchAndFilters));
    expect(opens, 1);
    expect(clears, 0);
    await tester.tap(find.text(loc.recommendationClearDiscovery));
    expect(clears, 1);
  });

  for (final leavePage in [false, true]) {
    testWidgets('date picker closes when scope is invalid: page=$leavePage', (
      tester,
    ) async {
      final text = TextEditingController();
      final page = ValueNotifier(true);
      final data = ValueNotifier(true);
      addTearDown(text.dispose);
      addTearDown(page.dispose);
      addTearDown(data.dispose);
      var datesChanged = 0;
      var collapses = 0;
      final ranges = <(DateTime?, DateTime?)>[];
      final state = MemorySearchPanel(
        visible: true,
        filter: SearchFilter(),
        text: text,
        captureDateScope: () => MemorySearchPanel.dateScope(
          parent: (changes: page, isCurrent: () => page.value),
          controller: data,
          isCurrent: () => data.value,
          isVisible: () => true,
        ),
        changeKeywords: (_) {},
        submitKeywords: (_) {},
        removeTag: (_) {},
        updateStart: (_) => datesChanged++,
        updateEnd: (_) => datesChanged++,
        updateRange: (start, end) => ranges.add((start, end)),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WidgetsMemorySearchPanel(
              state: state,
              onToggle: () => collapses++,
              onClear: () {},
              maxFilterHeight: 420,
              selectedCities: const {},
              cities: const ['Taipei'],
              onSelectedCities: (_) {},
            ),
          ),
        ),
      );
      final loc = lookupAppLocalizations(const Locale('en'));
      expect(
        tester.getTopLeft(find.text(loc.today)).dy,
        lessThan(tester.getTopLeft(find.text(loc.allCities)).dy),
      );
      expect(
        tester.getTopLeft(find.text(loc.allCities)).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
      );
      await tester.tap(find.text(loc.today));
      final now = DateUtils.dateOnly(DateTime.now());
      expect(ranges, [(now, now)]);
      await tester.tap(find.text(loc.recommendationCustomDates));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text(loc.startDate)).dy,
        lessThan(tester.getTopLeft(find.text(loc.allCities)).dy),
      );
      await tester.tap(find.text(loc.startDate));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      (leavePage ? page : data).value = false;
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(datesChanged, 0);
      await tester.tap(find.text(loc.recommendationViewResults));
      expect(collapses, 1);
      expect(ranges, [(now, now)]);
    });
  }
}
