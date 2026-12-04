import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';

void main() {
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
                      onPressed: () => openCalendarEditor(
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
                        closeDay: () => Navigator.pop(day),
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
