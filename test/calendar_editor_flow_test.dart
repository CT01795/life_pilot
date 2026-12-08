import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'calendar toolbar exposes the add action as enabled or disabled',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final allowed = ValueNotifier(false);
      addTearDown(allowed.dispose);
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: allowed,
              builder: (_, canAdd, _) => CalendarAppBar(
                monthLabel: 'December',
                monthColor: Colors.black,
                onPrevious: () {},
                onNext: () {},
                onToday: () {},
                onMonthTap: () {},
                onSharing: null,
                onAdd: canAdd ? () => opened++ : null,
              ),
            ),
          ),
        ),
      );
      final button = find.widgetWithIcon(IconButton, Icons.add);
      expect(tester.widget<IconButton>(button).tooltip, loc.addSchedule);
      expect(tester.widget<IconButton>(button).onPressed, isNull);
      allowed.value = true;
      await tester.pump();
      await tester.tap(button);
      expect(opened, 1);
    },
  );

  testWidgets('cancel keeps the day open; save refreshes and then closes it', (
    tester,
  ) async {
    final refreshed = <String>[];
    final event = EventItem(id: 'edited', name: 'Edited');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (day) => AlertDialog(
                  title: const Text('Day'),
                  actions: [
                    TextButton(
                      onPressed: () => openEventEditor(
                        day,
                        builder: (editor) => Scaffold(
                          body: Column(
                            children: [
                              TextButton(
                                onPressed: () => Navigator.pop(editor),
                                child: const Text('Cancel editor'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(editor, event),
                                child: const Text('Save editor'),
                              ),
                            ],
                          ),
                        ),
                        onSaved: (saved) async => refreshed.add(saved.id),
                        closeSource: () => Navigator.pop(day),
                      ),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
              ),
              child: const Text('Open day'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel editor'));
    await tester.pumpAndSettle();
    expect(find.text('Day'), findsOneWidget);
    expect(refreshed, isEmpty);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save editor'));
    await tester.pumpAndSettle();
    expect(find.text('Day'), findsNothing);
    expect(refreshed, ['edited']);
  });
}
