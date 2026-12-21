import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/memory_trace/widgets_memory_search_panel.dart';

void main() {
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
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: WidgetsMemorySearchPanel(state: state)),
        ),
      );
      await tester.tap(
        find.text(lookupAppLocalizations(const Locale('en')).startDate),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      (leavePage ? page : data).value = false;
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(datesChanged, 0);
    });
  }
}
