import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/calendar/model_calendar_schedule_conflict.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/calendar/widgets_calendar_conflict_dialog.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/app_navigator.dart' show scaffoldMessengerKey;
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'conflict overlap uses the original effective end and excludes touching boundaries',
    () {
      final first = DateTime(2026, 12, 9);
      final next = DateTime(2026, 12, 10);
      final draft = EventItem(
        id: 'draft',
        name: 'Overnight',
        startDate: first,
        endDate: next,
        startTime: const TimeOfDay(hour: 23, minute: 30),
        endTime: const TimeOfDay(hour: 1, minute: 0),
      );
      final existing = EventItem(
        id: 'existing',
        name: 'Late train',
        startDate: first,
        startTime: const TimeOfDay(hour: 23, minute: 0),
      );
      final touching = EventItem(
        id: 'touching',
        startDate: next,
        startTime: const TimeOfDay(hour: 1, minute: 0),
      );
      final report = describeCalendarScheduleConflicts(
        draft,
        calendarConflictInterval(draft),
        [existing, touching, draft],
      );
      expect(report.conflicts.single.existingName, 'Late train');
      expect(report.conflicts.single.overlap, (
        start: DateTime(2026, 12, 9, 23, 30),
        end: next,
      ));
    },
  );

  testWidgets('notebook editor keeps the draft after a failed save', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    final loc = lookupAppLocalizations(const Locale('en'));
    final day = DateTime(2026, 12, 9);
    final writes = <EventItem>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        scaffoldMessengerKey: scaffoldMessengerKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<EventItem>(
              MaterialPageRoute(
                builder: (_) => PageCalendarAdd.offline(
                  offlineAccount: 'local@example.test',
                  existingEvent: EventItem(
                    id: 'test-event',
                    name: 'Original',
                    description: 'Keep the note',
                    startDate: day,
                    repeatOptions: CalendarRepeatRule.everyWeek,
                    reminderOptions: const [CalendarReminderOption.oneHour],
                  ),
                  loadOfflineEventsOfDay: (_) async => [],
                  saveOffline: (event, {required isNew}) async {
                    expect(isNew, isFalse);
                    writes.add(event);
                    if (writes.length == 1) throw StateError('Write failed');
                    return const EditorSaveResult();
                  },
                ),
              ),
            ),
            child: const Text('Open editor'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextFormField, 'Original');
    expect(
      tester.getTopLeft(name).dy,
      lessThan(tester.getTopLeft(find.text(loc.startDate)).dy),
    );
    final advanced = find.text(loc.calendarEditorAdvanced);
    await tester.scrollUntilVisible(
      advanced,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining(loc.repeatOptionsEveryWeek), findsOneWidget);
    expect(
      find.textContaining(loc.reminderOptionsOneHourBefore),
      findsOneWidget,
    );
    expect(find.text('Keep the note'), findsNothing);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    expect(find.text('Keep the note'), findsOneWidget);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    await tester.ensureVisible(name);
    await tester.enterText(name, 'Updated draft');
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, loc.save);
    expect(tester.getBottomRight(save).dy, lessThan(470));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(PageCalendarAdd), findsOneWidget);
    expect(find.text('Updated draft'), findsOneWidget);
    expect(writes.single.description, 'Keep the note');
    await tester.tap(save);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.byType(PageCalendarAdd), findsNothing);
    expect(writes.map((event) => event.name), [
      'Updated draft',
      'Updated draft',
    ]);
    expect(writes.last.repeatOptions, CalendarRepeatRule.everyWeek);
    expect(writes.last.reminderOptions, [CalendarReminderOption.oneHour]);
  });

  test(
    'changing a sub-event draft leaves the original calendar row intact',
    () {
      final original = DateTime(2026, 12, 9);
      final edited = DateTime(2026, 12, 10);
      final event = EventItem(
        id: 'parent',
        subEvents: [EventItem(id: 'child', startDate: original)],
      );
      final controller = ControllerPageCalendarAdd(
        offlineAccount: 'local@example.test',
        tableName: 'calendar_events',
        existingEvent: event,
      );
      addTearDown(controller.dispose);
      controller.setDate(edited, isStart: true, index: 0);
      expect(event.subEvents.single.startDate, original);
      expect(controller.subEvents.single.startDate, edited);
    },
  );

  for (final removeDay in [false, true]) {
    testWidgets('calendar editor follows its source day (removed=$removeDay)', (
      tester,
    ) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final navigator = GlobalKey<NavigatorState>();
      late Route<void> source;
      var saved = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: Scaffold(
            body: TextButton(
              onPressed: () {
                source = MaterialPageRoute<void>(
                  builder: (_) => WidgetsRouteScope(
                    changes: active,
                    isCurrent: () => active.value,
                    child: Builder(
                      builder: (day) => Scaffold(
                        body: TextButton(
                          onPressed: () => openCalendarEditor(
                            day,
                            scope: (
                              changes: const AlwaysStoppedAnimation(true),
                              isCurrent: () => true,
                            ),
                            fromDayDialog: true,
                            createdMonthNavigation: (
                              visibleMonth: () => DateTime(2026, 1),
                              goTo: (_) async {
                                saved++;
                              },
                            ),
                            builder: (_) =>
                                const Scaffold(body: Text('Calendar editor')),
                          ),
                          child: const Text('Open editor'),
                        ),
                      ),
                    ),
                  ),
                );
                navigator.currentState!.push(source);
              },
              child: const Text('Open source day'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open source day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      expect(find.text('Calendar editor'), findsOneWidget);
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Unrelated route')),
        ),
      );
      await tester.pumpAndSettle();
      if (removeDay) {
        navigator.currentState!.removeRoute(source);
      } else {
        active.value = false;
      }
      await tester.pumpAndSettle();
      expect(find.text('Calendar editor', skipOffstage: false), findsNothing);
      expect(find.text('Unrelated route'), findsOneWidget);
      expect(saved, 0);
    });
  }

  testWidgets('conflict retry only reads the original unmodified draft', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final day = DateTime(2026, 12, 9);
    final nextDay = DateTime(2026, 12, 10);
    final reads = <DateTime>[];
    final writes = <EventItem>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        scaffoldMessengerKey: scaffoldMessengerKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<EventItem>(
                MaterialPageRoute(
                  builder: (_) => PageCalendarAdd.offline(
                    offlineAccount: 'local@example.test',
                    existingEvent: EventItem(
                      id: 'draft',
                      name: 'Appointment',
                      startDate: day,
                      endDate: day,
                      startTime: const TimeOfDay(hour: 10, minute: 0),
                    ),
                    loadOfflineEventsOfDay: (date) async {
                      reads.add(date);
                      if (reads.length.isOdd) throw StateError('Unavailable');
                      return [];
                    },
                    saveOffline: (event, {required isNew}) async {
                      writes.add(event);
                      return const EditorSaveResult();
                    },
                  ),
                ),
              ),
              child: const Text('Edit event'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit event'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.save));
    await tester.pumpAndSettle();
    expect(find.text(loc.calendarConflictReadFailed), findsOneWidget);
    expect(find.text(loc.calendarConflictTitle), findsNothing);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(reads, [day, day]);
    expect(writes, isEmpty);
    expect(find.text(loc.retry), findsNothing);

    await tester.tap(find.text(loc.save));
    await tester.pumpAndSettle();
    final staleRetry = tester
        .widget<TextButton>(find.widgetWithText(TextButton, loc.retry))
        .onPressed!;
    final controller = tester
        .element(find.byType(Form))
        .read<ControllerPageCalendarAdd>();
    controller.setDate(nextDay, isStart: false);
    controller.setDate(nextDay, isStart: true);
    await tester.pumpAndSettle();
    expect(find.text(loc.retry), findsNothing);
    staleRetry();
    await tester.pumpAndSettle();
    expect(reads, [day, day, day]);
    expect(writes, isEmpty);

    await tester.tap(find.text(loc.save));
    await tester.pumpAndSettle();
    expect(reads.last, nextDay);
    expect(writes.single.startDate, nextDay);
  });

  for (final lock in [false, true]) {
    testWidgets(
      'conflict cards use existing reads and protect saving (lock=$lock)',
      (tester) async {
        final loc = lookupAppLocalizations(const Locale('en'));
        final active = ValueNotifier(true);
        addTearDown(active.dispose);
        final day = DateTime(2026, 12, 9);
        final writes = <EventItem>[];
        var reads = 0;
        await tester.pumpWidget(
          MaterialApp(
            scaffoldMessengerKey: scaffoldMessengerKey,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push<EventItem>(
                    MaterialPageRoute(
                      builder: (_) => WidgetsRouteScope(
                        changes: active,
                        isCurrent: () => active.value,
                        child: PageCalendarAdd.offline(
                          offlineAccount: 'local@example.test',
                          existingEvent: EventItem(
                            id: 'draft',
                            name: 'Appointment',
                            startDate: day,
                            endDate: day,
                            startTime: const TimeOfDay(hour: 10, minute: 0),
                            endTime: const TimeOfDay(hour: 11, minute: 15),
                          ),
                          loadOfflineEventsOfDay: (date) async {
                            expect(date, day);
                            reads++;
                            return [
                              EventItem(
                                id: 'existing',
                                name: 'Team meeting',
                                startDate: day,
                                startTime: const TimeOfDay(
                                  hour: 10,
                                  minute: 30,
                                ),
                                endTime: const TimeOfDay(hour: 12, minute: 0),
                              ),
                            ];
                          },
                          saveOffline: (event, {required isNew}) async {
                            writes.add(event);
                            return const EditorSaveResult();
                          },
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Edit appointment'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Edit appointment'));
        await tester.pumpAndSettle();
        final field = find.widgetWithText(TextFormField, 'Appointment');
        await tester.enterText(field, 'Updated appointment');
        await tester.tap(find.text(loc.save));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text(loc.calendarConflictTitle), findsOneWidget);
        expect(find.text(loc.calendarConflictDraft), findsOneWidget);
        expect(find.text(loc.calendarConflictExisting), findsOneWidget);
        expect(find.text('Team meeting'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('Dec 9, 2026'),
          ),
          findsNWidgets(3),
        );
        final overlap = tester
            .widget<Text>(find.textContaining(loc.calendarConflictOverlap))
            .data!;
        expect(overlap, contains('10:30'));
        expect(overlap, contains('11:15'));
        expect(reads, 1);
        expect(writes, isEmpty);
        if (lock) {
          active.value = false;
        } else {
          await tester.tap(find.text(loc.calendarConflictBackToEdit));
        }
        await tester.pumpAndSettle();
        expect(find.text(loc.calendarConflictTitle), findsNothing);
        expect(writes, isEmpty);
        if (lock) {
          expect(
            find.byType(PageCalendarAdd, skipOffstage: false),
            findsNothing,
          );
        } else {
          expect(
            find.widgetWithText(TextFormField, 'Updated appointment'),
            findsOneWidget,
          );
          await tester.tap(find.text(loc.save));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(find.text(loc.calendarConflictSaveAnyway));
          await tester.pumpAndSettle();
          expect(reads, 2);
          expect(writes.single.name, 'Updated appointment');
        }
      },
    );
  }

  testWidgets('a conflict without permission has no save action', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final draft = EventItem(
      id: 'one',
      name: 'Draft',
      startDate: DateTime(2026, 12, 9),
      startTime: const TimeOfDay(hour: 10, minute: 0),
    );
    final other = EventItem(
      id: 'two',
      name: 'Existing',
      startDate: draft.startDate,
      startTime: const TimeOfDay(hour: 10, minute: 30),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => confirmCalendarConflict(
                context,
                report: describeCalendarScheduleConflicts(
                  draft,
                  calendarConflictInterval(draft),
                  [other],
                ),
                scope: (
                  changes: const AlwaysStoppedAnimation(true),
                  isCurrent: () => true,
                ),
                maySave: () => false,
              ),
              child: const Text('Conflict'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Conflict'));
    await tester.pumpAndSettle();
    expect(find.text(loc.calendarConflictBackToEdit), findsOneWidget);
    expect(find.text(loc.calendarConflictSaveAnyway), findsNothing);
  });

  testWidgets('a saved offline event returns even if its reminder fails', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var writes = 0;
    EventItem? result;
    final existing = EventItem(
      id: 'saved',
      name: 'Saved event',
      account: 'local@example.test',
      startDate: DateTime(2026, 12, 9),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        scaffoldMessengerKey: scaffoldMessengerKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await Navigator.of(context).push<EventItem>(
                    MaterialPageRoute(
                      builder: (_) => PageCalendarAdd.offline(
                        offlineAccount: existing.account!,
                        existingEvent: existing,
                        loadOfflineEventsOfDay: (_) async => [],
                        saveOffline: (_, {required isNew}) async {
                          expect(isNew, isFalse);
                          writes++;
                          return EditorSaveResult(
                            issues: Future.value(const [
                              EditorSaveIssue(EditorSaveIssueKind.reminder),
                            ]),
                          );
                        },
                      ),
                    ),
                  ),
              child: const Text('Edit event'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit event'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.save));
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(result?.id, 'saved');
    expect(find.textContaining(loc.editorSaved), findsOneWidget);
    expect(
      find.textContaining(loc.alarmSettingsSavedDeviceNotUpdated),
      findsOneWidget,
    );
    expect(find.byType(PageCalendarAdd), findsNothing);
  });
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
                month: DateTime(2026, 12),
                onPrevious: () {},
                onNext: () {},
                onToday: () {},
                onMonthSelected: (_) {},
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

  testWidgets(
    'cancel and save both return to the original day without changing month',
    (tester) async {
      final event = EventItem(
        id: 'edited',
        name: 'Edited',
        startDate: DateTime(2027, 1, 9),
      );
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
                          scope: (
                            changes: const AlwaysStoppedAnimation(true),
                            isCurrent: () => true,
                          ),
                          fromDayDialog: true,
                          createdMonthNavigation: (
                            visibleMonth: () => DateTime(2026, 12),
                            goTo: (_) async =>
                                fail('source day should not change'),
                          ),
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
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save editor'));
      await tester.pumpAndSettle();
      expect(find.text('Day'), findsOneWidget);
    },
  );

  testWidgets(
    'expired editor scope closes the editor and its confirmation under sign-in',
    (tester) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      late BuildContext editorContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openCalendarEditor(
                  context,
                  scope: (changes: active, isCurrent: () => active.value),
                  createdMonthNavigation: (
                    visibleMonth: () => DateTime(2025, 12),
                    goTo: (_) async => fail('expired editor must not publish'),
                  ),
                  builder: (_) => Scaffold(
                    body: Builder(
                      builder: (context) {
                        editorContext = context;
                        return TextButton(
                          onPressed: () => showConfirmationDialog(
                            context: context,
                            content: 'Private conflict details',
                            confirmText: 'Continue',
                            cancelText: 'Cancel',
                          ),
                          child: const Text('Private schedule'),
                        );
                      },
                    ),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      expect(find.text('Private schedule'), findsOneWidget);
      await tester.tap(find.text('Private schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Private conflict details'), findsOneWidget);
      showDialog<void>(
        context: editorContext,
        builder: (_) => const AlertDialog(content: Text('Sign in again')),
      );
      await tester.pumpAndSettle();
      active.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Private schedule', skipOffstage: false), findsNothing);
      expect(
        find.text('Private conflict details', skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Sign in again'), findsOneWidget);
    },
  );

  for (final start in [DateTime(2026, 12, 20), DateTime(2027, 1, 3)]) {
    testWidgets(
      'new calendar event only navigates when its month changes: $start',
      (tester) async {
        final destinations = <DateTime?>[];
        final event = EventItem(id: 'new', name: 'New', startDate: start);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openCalendarEditor(
                    context,
                    scope: (
                      changes: const AlwaysStoppedAnimation(true),
                      isCurrent: () => true,
                    ),
                    createdMonthNavigation: (
                      visibleMonth: () => DateTime(2026, 12),
                      goTo: (destination) async =>
                          destinations.add(destination),
                    ),
                    builder: (editor) => Scaffold(
                      body: TextButton(
                        onPressed: () => Navigator.pop(editor, event),
                        child: const Text('Save new event'),
                      ),
                    ),
                  ),
                  child: const Text('Add event'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Add event'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save new event'));
        await tester.pumpAndSettle();
        expect(destinations, [if (start.year != 2026) DateTime(2027, 1)]);
        expect(find.text('Add event'), findsOneWidget);
      },
    );
  }
}
