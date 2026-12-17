import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';

void main() {
  testWidgets('search ignores the same date and closes a stale picker', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final keywords = TextEditingController();
    addTearDown(keywords.dispose);
    final nav = GlobalKey<NavigatorState>();
    var dateChanges = 0;
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: buildEventSearchPanel(
            loc: loc,
            captureDateScope: () =>
                (changes: active, isCurrent: () => active.value),
            filter: SearchFilter(startDate: DateTime(2026, 3, 15)),
            textController: keywords,
            showDate: true,
            onChanged: (_) {},
            onSubmitted: (_) {},
            onRemoveTag: (_) {},
            onStart: (_) => dateChanges++,
            onEnd: (_) => dateChanges++,
          ),
        ),
      ),
    );
    final buttons = find.byIcon(Icons.date_range);
    await tester.tap(buttons.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(dateChanges, 0);

    await tester.tap(buttons.last);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    nav.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Sign in'))),
    );
    await tester.pumpAndSettle();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog, skipOffstage: false), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
    expect(dateChanges, 0);
  });
}
