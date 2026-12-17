import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/widgets_schedule_datetime_dialog.dart';
import 'package:life_pilot/event/event_date_time_parser.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets('schedule dialog returns its date and time separately', (
    tester,
  ) async {
    ScheduleDateTimeChoice? choice;
    final date = DateTime(2026, 9, 15);
    const time = TimeOfDay(hour: 18, minute: 30);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => choice = await showScheduleDateTimeDialog(
              context,
              title: 'Trip',
              initialDate: date,
              initialTime: time,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(choice?.date, date);
    expect(choice?.time, time);
  });

  test('dashboard dates are converted back to the device timezone', () {
    final parsed = EventDateTimeParser.parseDate('2026-09-14T16:00:00.000Z');

    expect(parsed, isNotNull);
    expect(parsed!.isUtc, isFalse);
    expect(parsed.toUtc(), DateTime.utc(2026, 9, 14, 16));
  });
}
