import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/service_calendar_month.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_view.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  DataStorageLocation storage = DataStorageLocation.cloud;

  @override
  DataStorageLocation get preferredStorage => storage;

  @override
  String? get currentAccount => 'viewer@example.com';

  @override
  bool get accountVerificationBlocked => false;

  @override
  bool get isVendor => false;

  @override
  Future<void> refreshSubscriptionUsage({bool notify = true}) async {}
}

class _Notifications implements ControllerNotification {
  final pending = Completer<bool>();

  @override
  Future<bool> syncEventReminder({
    required EventItem event,
    String? previousEventId,
    bool initializeFirst = false,
    bool cancelOnly = false,
  }) => pending.future;

  @override
  Future<NotificationResult> cancelAllEventReminders({
    required String eventId,
  }) async => NotificationResult(success: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ScopedCalendar extends ControllerCalendar {
  _ScopedCalendar({
    required super.auth,
    required super.modelCalendar,
    required super.localeProvider,
  }) : super(
         serviceEvent: ServiceEvent(),
         controllerNotification: _Notifications(),
         serviceWeather: ServiceWeather(),
         tableName: TableNames.calendarEvents,
         toTableName: TableNames.memoryTrace,
         closeText: 'Close',
       );

  @override
  Future<Set<String>> calendarMemoryIds(Set<String> ids) async => {};
}

class _Model extends ModelCalendar {
  final List<EventItem> saved = [];
  final List<DateTime> requests = [];
}

class _Events extends ServiceEvent {
  _Events(this.model);
  final _Model model;
  int saves = 0;

  @override
  Future<void> saveEvent({
    required String currentAccount,
    required EventItem event,
    required bool isNew,
    required String tableName,
    String? originalAccount,
    bool? originalIsApproved,
  }) async {
    expect(isNew, isTrue);
    expect(tableName, TableNames.calendarEvents);
    saves++;
    model.saved.add(event);
  }

  @override
  Future<void> deleteEvent({
    required String currentAccount,
    required EventItem event,
    required String tableName,
  }) async => model.saved.removeWhere((row) => row.id == event.id);
}

class _Loader extends ServiceCalendarMonth {
  final _Model model;
  _Loader(this.model);
  Completer<List<EventItem>>? read;
  @override
  Future<List<EventItem>> loadMonth(
    ModelCalendarMonthQuery query, {
    bool Function()? shouldContinue,
    void Function(List<EventItem>)? onEventsReady,
    void Function(bool available)? onHolidayStatus,
  }) async {
    model.requests.add(query.month);
    if (read case final pending?) return pending.future;
    return List.of(model.saved);
  }
}

// Drive the editor's real save controller without invoking plugins.
class _SavedEditor extends NavigatorObserver {
  _SavedEditor({this.cancel = false});
  final bool cancel;
  bool? deviceUpdated;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! MaterialPageRoute) return;
    final routeContent = route.builder(navigator!.context);
    final page = routeContent is WidgetsRouteScope
        ? routeContent.child
        : routeContent;
    if (page is! PageCalendarAdd) return;
    scheduleMicrotask(() async {
      final copy = page.templateEvent!;
      if (!cancel) {
        deviceUpdated = await page.controllerCalendar!
            .saveEventWithNotification(newEvent: copy);
      }
      navigator!.pop(cancel ? null : copy);
    });
  }
}

void main() {
  testWidgets(
    'changing storage closes the day and reminder, not a newer route',
    (tester) async {
      final month = DateTime(2026, 10);
      final auth = _Auth();
      final locale = ProviderLocale(locale: const Locale('en'));
      final event = EventItem(
        id: 'event',
        name: 'Original event',
        account: auth.currentAccount,
        startDate: month,
        subEvents: [EventItem(id: 'detail', name: 'Calendar sub-event')],
      );
      final model = ModelCalendar()..currentMonth = month;
      model.cacheMonthEvents(month, [event]);
      final calendar = _ScopedCalendar(
        auth: auth,
        modelCalendar: model,
        localeProvider: locale,
      );
      addTearDown(() {
        calendar.dispose();
        auth.dispose();
        locale.dispose();
      });
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerCalendar>.value(
          value: calendar,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openDayDialog(context, calendar, month),
                  child: const Text('Open day'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open day'));
      await tester.pumpAndSettle();
      final day = find.byType(CalendarDayView);
      expect(day, findsOneWidget);
      expect(find.textContaining('Calendar sub-event'), findsOneWidget);
      await tester.tap(find.text('Original event'));
      await tester.pumpAndSettle();
      expect(day, findsOneWidget);
      final context = tester.element(day);
      final loc = AppLocalizations.of(context)!;
      expect(find.byTooltip(loc.addToMemoryHint), findsOneWidget);
      expect(find.byTooltip(loc.eventCompleted), findsNothing);
      await tester.tap(find.byTooltip(loc.setAlarm));
      await tester.pumpAndSettle();
      final reminder = find.widgetWithText(
        AlertDialog,
        loc.alarmDialogTitle,
        skipOffstage: false,
      );
      expect(reminder, findsOneWidget);
      unawaited(
        Navigator.of(context).push<void>(
          DialogRoute(
            context: context,
            builder: (_) => const AlertDialog(content: Text('Sign-in prompt')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      auth.storage = DataStorageLocation.local;
      auth.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDayView, skipOffstage: false), findsNothing);
      expect(reminder, findsNothing);
      expect(find.text('Sign-in prompt'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final crossMonth in [false, true]) {
    for (final cancel in [false, true]) {
      testWidgets(
        '${cancel ? 'cancel' : 'copy'} shared event preserves ${crossMonth ? 'cross-month' : 'current'} grid',
        (tester) async {
          final month = DateTime(2026, 10);
          Set<String> gridIds(ModelCalendar grid) => {
            for (var index = 0; index < grid.getWeeks(month).length; index++)
              for (final row in grid.eventRowsForWeek(month, index))
                row.event.id,
          };
          final auth = _Auth();
          final locale = ProviderLocale(locale: const Locale('en'));
          final shared = EventItem(
            id: 'shared',
            name: 'Shared',
            account: 'owner@example.com',
            startDate: crossMonth
                ? DateTime(2026, 9, 30)
                : DateTime(2026, 10, 20),
            endDate: crossMonth ? DateTime(2026, 10, 2) : null,
          );
          final own = EventItem(
            id: 'own',
            name: 'Own',
            account: auth.currentAccount,
            startDate: DateTime(2026, 10, 20),
          );
          final model = _Model()..currentMonth = month;
          model.saved.addAll([own, shared]);
          model.cacheMonthEvents(month, List.of(model.saved));
          model.cacheMonthEvents(DateTime(2026, 9), [shared]);
          model.cacheMonthEvents(DateTime(2026, 11), [shared]);
          final loader = _Loader(model);
          final events = _Events(model);
          final notifications = _Notifications();
          final calendar = ControllerCalendar(
            modelCalendar: model,
            monthLoader: loader,
            serviceEvent: events,
            auth: auth,
            controllerNotification: notifications,
            serviceWeather: ServiceWeather(),
            localeProvider: locale,
            tableName: TableNames.calendarEvents,
            toTableName: TableNames.memoryTrace,
            closeText: 'Close',
          );
          addTearDown(() {
            calendar.dispose();
            auth.dispose();
            locale.dispose();
          });
          final observer = _SavedEditor(cancel: cancel);
          EventItem? returned;
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<ControllerAuth>.value(value: auth),
                ChangeNotifierProvider<ControllerCalendar>.value(
                  value: calendar,
                ),
              ],
              child: MaterialApp(
                locale: const Locale('en'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                navigatorObservers: [observer],
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      child: const Text('Copy'),
                      onPressed: () async {
                        returned = await copyEventToAnotherPage(
                          context: context,
                          event: shared,
                          sourceScope: (
                            changes: calendar,
                            isCurrent: calendar.captureCalendarMemoryScope(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Copy'));
          await tester.pumpAndSettle();
          Future<void>? obsoleteRead;
          if (!cancel && crossMonth) {
            loader.read = Completer<List<EventItem>>();
            obsoleteRead = calendar.reloadEvents(month: month, notify: false);
            await tester.pump();
          }
          final loc = AppLocalizations.of(
            tester.element(find.byType(ListTile).first),
          )!;
          await tester.tap(find.text(loc.personalEvent));
          await tester.pumpAndSettle();
          if (!cancel) {
            expect(returned, isNull);
            expect(events.saves, 1);
            expect(gridIds(model), contains(model.saved.last.id));
            expect(find.byType(PageCalendarAdd), findsOneWidget);
          }
          if (obsoleteRead != null) {
            await calendar.deleteEvent(own);
            loader.read!.complete([own, shared]);
            await obsoleteRead;
            await tester.pumpAndSettle();
            expect(gridIds(model), isNot(contains(own.id)));
          }
          if (!cancel) {
            notifications.pending.complete(false);
            await tester.pumpAndSettle();
            expect(observer.deviceUpdated, isFalse);
            expect(events.saves, 1);
          }
          if (cancel) {
            expect(returned, isNull);
            expect(events.saves, 0);
            expect(model.requests, isEmpty);
            expect(gridIds(model), {'own', 'shared'});
            expect(model.cachedEventsOfDay(DateTime(2026, 9, 15)), isNotNull);
            expect(model.cachedEventsOfDay(DateTime(2026, 11, 15)), isNotNull);
          } else {
            expect(returned, isNotNull);
            expect(returned!.account, auth.currentAccount);
            expect(shared.account, 'owner@example.com');
            expect(model.requests, crossMonth ? [month] : isEmpty);
            expect(calendar.currentMonth, month);
            expect(
              gridIds(model),
              unorderedEquals([if (!crossMonth) 'own', 'shared', returned!.id]),
            );
            expect(
              calendar
                  .getEventsOfDay(
                    crossMonth ? DateTime(2026, 10, 1) : DateTime(2026, 10, 20),
                  )
                  .map((event) => event.id),
              containsAll(['shared', returned!.id]),
            );
            expect(model.cachedEventsOfDay(DateTime(2026, 9, 15)), isEmpty);
            expect(model.cachedEventsOfDay(DateTime(2026, 11, 15)), isEmpty);
            if (crossMonth) {
              expect(
                calendar
                    .getEventsOfDay(DateTime(2026, 9, 30))
                    .map((event) => event.id),
                contains(returned!.id),
              );
            }
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
