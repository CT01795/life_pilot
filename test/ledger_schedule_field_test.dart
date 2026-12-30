import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';
import 'package:life_pilot/utils/controller_ledger_schedule_draft.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_schedule_field.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  test('date and time edits preserve the other fields of the draft', () {
    final draft = ControllerLedgerScheduleDraft(
      DateTime(2026, 3, 9, 13, 42, 17, 25, 30),
    );
    draft.selectDate(DateTime(2025, 12, 31, 16, 20));
    expect(draft.value, DateTime(2025, 12, 31, 13, 42, 17, 25, 30));
    draft.selectTime(const TimeOfDay(hour: 8, minute: 15));
    expect(draft.value, DateTime(2025, 12, 31, 8, 15, 17, 25, 30));
  });

  for (final width in [290.0, 420.0]) {
    testWidgets('schedule card reflows at width $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 650);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var dateTaps = 0;
      var timeTaps = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: WidgetsLedgerScheduleField(
                value: DateTime(2026, 3, 9, 13, 42),
                onDate: () => dateTaps++,
                onTime: () => timeTaps++,
                onToday: () {},
              ),
            ),
          ),
        ),
      );
      final date = find.text(loc.recordDate);
      final time = find.text(loc.recordTime);
      if (width < 320) {
        expect(
          tester.getTopLeft(time).dy,
          greaterThan(tester.getTopLeft(date).dy),
        );
      } else {
        expect(tester.getTopLeft(time).dy, tester.getTopLeft(date).dy);
      }
      await tester.tap(date);
      expect((dateTaps, timeTaps), (1, 0));
      await tester.tap(time);
      expect((dateTaps, timeTaps), (1, 1));
    });
  }

  testWidgets(
    'cancel preserves the draft and today preserves time until save',
    (tester) async {
      final initial = DateTime(2025, 12, 4, 13, 42, 17);
      final saves = <PointRecordPreview>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPointRecordDialog(
                  context,
                  PointRecordPreview(
                    description: 'Saved date',
                    value: 3,
                    date: initial,
                  ),
                  onSave: (record) async => saves.add(record),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      final date = find.text(loc.recordDate);
      await tester.ensureVisible(date);
      await tester.tap(date);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text(
            MaterialLocalizations.of(
              tester.element(find.byType(DatePickerDialog)),
            ).cancelButtonLabel,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final schedule = find.byType(WidgetsLedgerScheduleField);
      expect(
        tester.widget<WidgetsLedgerScheduleField>(schedule).value,
        initial,
      );
      await tester.ensureVisible(date);
      await tester.tap(date);
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byType(DatePickerDialog)),
      ).pop(DateTime(2025, 12, 5));
      await tester.pumpAndSettle();
      expect(
        tester.widget<WidgetsLedgerScheduleField>(schedule).value,
        DateTime(2025, 12, 5, 13, 42, 17),
      );
      final time = find.text(loc.recordTime);
      await tester.ensureVisible(time);
      await tester.tap(time);
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byType(TimePickerDialog)),
      ).pop(const TimeOfDay(hour: 8, minute: 15));
      await tester.pumpAndSettle();
      expect(
        tester.widget<WidgetsLedgerScheduleField>(schedule).value,
        DateTime(2025, 12, 5, 8, 15, 17),
      );
      final today = DateTime.now();
      final todayButton = find.text(loc.ledgerRecordBackToToday);
      await tester.ensureVisible(todayButton);
      await tester.tap(todayButton);
      await tester.pumpAndSettle();
      expect(saves, isEmpty);
      final draft = tester.widget<WidgetsLedgerScheduleField>(schedule).value;
      expect(DateUtils.isSameDay(draft, today), isTrue);
      expect((draft.hour, draft.minute, draft.second), (8, 15, 17));
      await tester.tap(find.widgetWithText(ElevatedButton, loc.save));
      await tester.pumpAndSettle();
      expect(saves.single.date, draft);
    },
  );
}
