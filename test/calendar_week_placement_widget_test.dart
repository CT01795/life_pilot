import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_week_layout.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';

class _Event extends EventItem {
  _Event()
    : super(
        id: 'a',
        name: 'Event',
        startDate: DateTime(2026, 10, 6),
        endDate: DateTime(2026, 10, 8),
      );
  int reads = 0;
  @override
  DateTime? get startDate {
    reads++;
    return super.startDate;
  }
}

class _Calendar extends ChangeNotifier implements ControllerCalendar {
  _Calendar(EventItem event)
    : rows = ModelCalendarWeekLayout([
        event,
      ]).forWeek(DateTime(2026, 10, 4), DateTime(2026, 10, 10));
  final List<EventWithRow> rows;
  @override
  List<EventWithRow> getEventRowsForWeek({
    required DateTime month,
    required int weekIndex,
  }) => rows;
  @override
  Color eventOwnerColor(EventItem event) => Colors.blue;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('month highlights only the most recently opened date', (
    tester,
  ) async {
    final week = List.generate(7, (i) => DateTime(2021, 10, 3 + i));
    final changes = ChangeNotifier();
    addTearDown(changes.dispose);
    final requests = <DateTime, Completer<void>>{};
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Align(
            child: SizedBox(
              width: 280,
              height: 120,
              child: CalendarMonthGrid(
                month: week.first,
                weeks: [week],
                changes: changes,
                readRows: (_) => const [],
                onDayPressed: (_, date) =>
                    (requests[date] = Completer<void>()).future,
                eventColor: (_) => Colors.blue,
              ),
            ),
          ),
        ),
      ),
    );

    FontWeight? weight(int day) =>
        tester.widget<Text>(find.text('$day')).style!.fontWeight;
    await tester.tap(find.text('3'));
    await tester.pump();
    expect(weight(3), FontWeight.w800);
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(weight(3), FontWeight.w600);
    expect(weight(5), FontWeight.w800);
    requests[week.first]!.complete();
    await tester.pump();
    expect(weight(5), FontWeight.w800);
    requests[week[2]]!.complete();
    await tester.pump();
    expect(weight(5), FontWeight.w600);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resizing and rebuilds reuse placement while scaling its pixels',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final event = _Event();
      final controller = _Calendar(event);
      addTearDown(controller.dispose);
      final week = List.generate(7, (i) => DateTime(2026, 10, 4 + i));
      Widget app(double width) => MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              height: 160,
              child: CalendarMonthGrid(
                month: DateTime(2026, 10),
                weeks: [week],
                changes: controller,
                readRows: (index) => controller.getEventRowsForWeek(
                  month: DateTime(2026, 10),
                  weekIndex: index,
                ),
                onDayPressed: (_, _) async {},
                eventColor: controller.eventOwnerColor,
              ),
            ),
          ),
        ),
      );
      for (final width in [350.0, 700.0, 350.0]) {
        await tester.pumpWidget(app(width));
        await tester.pumpAndSettle();
        final row = tester.widget<PositionedDirectional>(
          find.descendant(
            of: find.byType(CalendarMonthGrid),
            matching: find.byType(PositionedDirectional),
          ),
        );
        expect(row.start, closeTo(2 * width / 7, .001));
        expect(row.end, closeTo(2 * width / 7, .001));
        expect(event.reads, 1);
        controller.notifyListeners();
        await tester.pump();
        expect(event.reads, 1);
        expect(tester.takeException(), null);
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
}
