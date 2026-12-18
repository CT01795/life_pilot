import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets('midnight moves today highlights without rereading a week', (
    tester,
  ) async {
    var now = DateTime(2026, 8, 29, 23, 59);
    var checks = 0;
    var weekReads = 0;
    final rollover = CalendarDayRollover(() => checks++, now: () => now);
    final monthChanges = ValueNotifier(0);
    addTearDown(monthChanges.dispose);
    final month = DateTime(2026, 8);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CalendarTodayScope(
          notifier: rollover,
          child: Scaffold(
            body: Column(
              children: [
                WeekDayHeader(month: month),
                Expanded(
                  child: CalendarMonthGrid(
                    month: month,
                    weeks: [
                      [for (var d = 23; d <= 29; d++) DateTime(2026, 8, d)],
                      [for (var d = 30; d <= 36; d++) DateTime(2026, 8, d)],
                    ],
                    changes: monthChanges,
                    readRows: (_) {
                      weekReads++;
                      return [];
                    },
                    onDayPressed: (_, _) async {},
                    eventColor: (_) => Colors.lightBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Color? color(String text) =>
        tester.widget<Text>(find.text(text)).style?.color;
    final loc = lookupAppLocalizations(const Locale('en'));
    expect(color('29'), Colors.blueAccent);
    expect(color(loc.weekDaySat), Colors.blueAccent);
    expect(weekReads, 2);

    now = DateTime(2026, 8, 30);
    await tester.pump(const Duration(minutes: 1));
    expect(color('29'), Colors.black);
    expect(color('30'), Colors.blueAccent);
    expect(color(loc.weekDaySun), Colors.blueAccent);
    expect(checks, 1);

    now = DateTime(2026, 9, 1);
    rollover.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(color(loc.weekDaySun), Colors.black);
    expect(color(loc.weekDayTue), Colors.black);
    expect(color('1'), Colors.blueAccent);
    expect(
      tester.widget<CalendarMonthGrid>(find.byType(CalendarMonthGrid)).month,
      month,
    );
    expect(weekReads, 2);
    expect(checks, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    rollover.dispose();
  });
}
