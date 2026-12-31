import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_read_feedback.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'only the latest day can open and a failed read retries before opening',
    (tester) async {
      var revision = 0;
      bool Function() begin() {
        final request = ++revision;
        return () => request == revision;
      }

      final reads = <Completer<List<EventItem>?>>[];
      final outcomes = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: CalendarDayReadFeedback(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => runCalendarDayOpen(
                    context: context,
                    date: DateTime(2026, 9, 15),
                    begin: begin,
                    changes: const AlwaysStoppedAnimation(true),
                    read: () {
                      final request = Completer<List<EventItem>?>();
                      reads.add(request);
                      return request.future;
                    },
                    onOpened: (events) async => outcomes.add(
                      events.isEmpty ? 'empty' : events.single.id,
                    ),
                  ),
                  child: const Text('Open day'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open day'));
      await tester.tap(find.text('Open day'));
      await tester.pump(const Duration(milliseconds: 130));
      final loc = lookupAppLocalizations(const Locale('en'));
      final date = MaterialLocalizations.of(
        tester.element(find.text('Open day')),
      ).formatMediumDate(DateTime(2026, 9, 15));
      expect(find.text(loc.calendarDayReading(date)), findsOneWidget);
      reads[0].complete([]);
      reads[1].completeError(StateError('read failed'));
      await tester.pumpAndSettle();
      expect(outcomes, isEmpty);
      final retry = find.widgetWithText(TextButton, 'Retry');
      final position = tester.getRect(retry);
      await tester.tap(retry);
      await tester.tap(retry);
      expect(reads, hasLength(3));
      await tester.pump();
      expect(tester.getRect(retry), position);
      expect(tester.widget<TextButton>(retry).onPressed, isNull);
      reads[2].complete([EventItem(id: 'latest', name: 'Latest')]);
      await tester.pumpAndSettle();
      expect(outcomes, ['latest']);

      // A visible error does not block another date selection.
      await tester.tap(find.text('Open day'));
      reads.last.completeError(StateError('first date failed'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Open day'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Retry'), findsNothing);
      reads.last.completeError(StateError('second date failed'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      final source = tester.element(find.text('Open day'));
      final navigator = Navigator.of(source);
      unawaited(
        navigator.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Another page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsNothing);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsNothing);
    },
  );
}
