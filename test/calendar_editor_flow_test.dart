import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/app_navigator.dart' show scaffoldMessengerKey;
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

void main() {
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
                      return true;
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
                          return false;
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
    expect(find.textContaining(loc.eventSaved), findsOneWidget);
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
    'cancel leaves the day open; saving closes it without a callback',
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
      expect(find.text('Day'), findsNothing);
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
