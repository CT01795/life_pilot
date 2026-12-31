import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/model_calendar_creation_date.dart';
import 'package:life_pilot/calendar/widgets_calendar_memory_flow.dart';
import 'package:life_pilot/calendar/controller_offline_calendar.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart'
    show editCalendarReminderSettings, runCalendarDayOpen;
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_read_feedback.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_view.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class PageOfflineCalendar extends StatefulWidget {
  const PageOfflineCalendar({
    required this.controller,
    super.key,
    this.onCopy,
    this.onAccounting,
    this.onPoints,
  });
  final ControllerOfflineCalendar controller;
  final Future<void> Function(EventItem, RouteViewScope)? onCopy;
  final Future<void> Function(EventItem, BuildContext)? onAccounting, onPoints;

  @override
  State<PageOfflineCalendar> createState() => _PageOfflineCalendarState();
}

class _PageOfflineCalendarState extends State<PageOfflineCalendar> {
  ControllerOfflineCalendar get _controller => widget.controller;
  late final CalendarDayRollover _rollover;
  static const _baseYear = ControllerOfflineCalendar.firstMonthYear;
  int _pageOf(DateTime date) => (date.year - _baseYear) * 12 + date.month - 1;
  DateTime _monthOf(int page) => DateTime(_baseYear, page + 1);
  late final _pager = CalendarMonthPageController(
    initialPage: _pageOf(_controller.month),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_loadedLocale == locale) return;
    final firstOpen = _loadedLocale == null;
    _loadedLocale = locale;
    final visibleRead = _controller.openVisibleMonth(
      locale,
      reminderCloseText: firstOpen ? AppLocalizations.of(context)!.close : null,
    );
    unawaited(visibleRead);
    if (firstOpen) {
      _rollover = CalendarDayRollover(
        () => unawaited(_controller.checkRecurringEvents()),
      );
      unawaited(
        visibleRead.then((_) async {
          if (mounted) await _controller.checkRecurringEvents();
        }),
      );
    }
  }

  Locale? _loadedLocale;

  @override
  void dispose() {
    _rollover.dispose();
    _pager.dispose();
    super.dispose();
  }

  Future<void> _edit(DateTime day, {EventItem? event, BuildContext? dialog}) {
    final controller = _controller;
    final profile = controller.records.profile;
    bool current() =>
        mounted &&
        identical(controller, _controller) &&
        identical(controller.records.access.active, profile) &&
        profile.validAt(DateTime.now());
    return openCalendarEditor(
      dialog ?? context,
      scope: (changes: controller.records.access, isCurrent: current),
      createdMonthNavigation: event == null
          ? (
              visibleMonth: () => controller.month,
              goTo: (destination) async {
                if (current()) await _goTo(destination);
              },
            )
          : null,
      builder: (_) => PageCalendarAdd.offline(
        offlineAccount: _controller.account,
        loadOfflineEventsOfDay: _controller.readEventsForConflict,
        saveOffline: _controller.saveWithFeedback,
        existingEvent: event,
        initialDate: day,
      ),
      fromDayDialog: dialog != null,
    );
  }

  Future<void> _openDay(BuildContext source, DateTime day) async {
    if (!mounted) return;
    final controller = _controller;
    final access = controller.records.access;
    final profile = controller.records.profile;
    bool isCurrent() =>
        mounted &&
        identical(controller, _controller) &&
        identical(access.active, profile) &&
        profile.validAt(DateTime.now());
    if (!isCurrent()) return;
    await runCalendarDayOpen(
      context: source,
      date: day,
      changes: Listenable.merge([controller, access]),
      begin: () {
        final request = controller.beginDayOpen();
        return () => isCurrent() && request();
      },
      read: () => controller.readDayForOpen(day),
      onOpened: (_) => _showDay(day, isCurrent),
    );
  }

  Future<void> _showDay(DateTime day, bool Function() isCurrent) async {
    final access = _controller.records.access;
    final controller = _controller;
    final scope = (changes: access, isCurrent: isCurrent);
    await showDialog<void>(
      context: context,
      builder: (_) => CalendarDayView(
        date: day,
        changes: controller,
        scope: scope,
        offline: true,
        events: () => controller.eventsOfDay(day),
        memorySource: controller.memorySourceForDay(isCurrent),
        onAdd: (dialog) => unawaited(_edit(day, dialog: dialog)),
        actions: (dialog, event) {
          if (event.isHoliday) {
            return const CalendarDayActions();
          }
          return CalendarDayActions(
            delete: () => controller.delete(event),
            onCopy: widget.onCopy == null
                ? null
                : () => unawaited(
                    widget.onCopy!(event, (
                      changes: Listenable.merge([scope.changes, controller]),
                      isCurrent: () => dialog.mounted && scope.isCurrent(),
                    )),
                  ),
            onAccounting: widget.onAccounting == null
                ? null
                : () => unawaited(widget.onAccounting!(event, dialog)),
            onPoints: widget.onPoints == null
                ? null
                : () => unawaited(widget.onPoints!(event, dialog)),
            saveMemory: () => runCalendarMemorySave(
              dialog,
              event: event,
              scope: scope,
              readExisting: () async =>
                  (await controller.records.calendarMemoryIds({
                    event.id,
                  })).contains(event.id),
              save: (replace) async {
                await controller.records.addCalendarMemory(
                  event.id,
                  day,
                  replaceExisting: replace,
                );
                return true;
              },
            ),
            alarm: () => editCalendarReminderSettings(
              context: dialog,
              event: event,
              scope: scope,
              save: (settings) => controller.saveReminderSettings(
                event: event,
                settings: settings,
              ),
            ),
            edit: () => unawaited(_edit(day, event: event, dialog: dialog)),
          );
        },
      ),
    );
  }

  Future<void> _goTo(DateTime day) {
    final load = _controller.goTo(day);
    _pager.showMonth(_pageOf(day));
    return load;
  }

  void _step(int change) => unawaited(
    _goTo(DateTime(_controller.month.year, _controller.month.month + change)),
  );

  @override
  Widget build(BuildContext context) => CalendarTodayScope(
    notifier: _rollover,
    child: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final month = _controller.month;
        return Column(
          children: [
            CalendarAppBar(
              month: month,
              firstYear: _baseYear,
              captureMonthScope: () {
                final calendar = _controller;
                return (
                  changes: calendar.records.access,
                  isCurrent: () =>
                      mounted &&
                      identical(calendar, _controller) &&
                      !calendar.notifierDisposed &&
                      calendar.canAdd,
                );
              },
              onPrevious: () => _step(-1),
              onNext: () => _step(1),
              onToday: () => unawaited(_goTo(DateTime.now())),
              // Saving checks the selected date independently of the month read.
              onAdd: _controller.canAdd
                  ? () => unawaited(
                      _edit(calendarCreationDate(month, DateTime.now())),
                    )
                  : null,
              onSharing: null,
              onMonthSelected: _goTo,
            ),
            Expanded(
              child: CalendarDayReadFeedback(
                child: CalendarViewport(
                  weekdayHeader: WeekDayHeader(month: month),
                  loading: _controller.visibleEventsLoading,
                  eventsFailed: _controller.error != null,
                  hasSnapshot: _controller.grid.monthSnapshot(month) != null,
                  retryingEvents: _controller.retryingVisibleEvents,
                  holidaysUnavailable: _controller.visibleHolidaysUnavailable,
                  retryingHolidays: _controller.retryingVisibleHolidays,
                  onRetryHolidays: _controller.visibleHolidayRetry,
                  onRetry: _controller.visibleMonthRetry,
                  monthView: CalendarMonthPager(
                    controller: _pager,
                    onPageChanged: (index) {
                      final next = _monthOf(index);
                      if (next != _controller.month) {
                        unawaited(_controller.goTo(next));
                      }
                    },
                    itemBuilder: (context, index) {
                      final displayed = _monthOf(index);
                      return CalendarMonthGrid(
                        key: ValueKey(displayed),
                        month: displayed,
                        weeks: _controller.grid.getWeeks(displayed),
                        changes: _controller,
                        readRows: (index) =>
                            _controller.grid.eventRowsForWeek(displayed, index),
                        onDayPressed: _openDay,
                        eventColor: (_) => Colors.lightBlue,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
