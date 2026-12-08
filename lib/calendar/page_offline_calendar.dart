import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/model_calendar_creation_date.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_frame.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/controller_offline_calendar.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart'
    show editCalendarReminderSettings, loadCalendarDayOrShowRetry;
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_card.dart';
import 'package:life_pilot/calendar/widgets_calendar_trailing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';
import 'package:provider/provider.dart';

class PageOfflineCalendar extends StatefulWidget {
  const PageOfflineCalendar({
    required this.records,
    super.key,
    this.onCopy,
    this.onAccounting,
    this.onPoints,
  });
  final ControllerOfflineRecords records;
  final Future<bool> Function(EventItem)? onCopy;
  final Future<void> Function(EventItem, BuildContext)? onAccounting, onPoints;

  @override
  State<PageOfflineCalendar> createState() => _PageOfflineCalendarState();
}

class _PageOfflineCalendarState extends State<PageOfflineCalendar> {
  late final _controller = ControllerOfflineCalendar(
    widget.records,
    notifications: context.read<ControllerNotification?>(),
  );
  static const _baseYear = 1900;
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
    _controller.locale = locale;
    unawaited(_controller.goTo(_controller.month));
    if (firstOpen) {
      unawaited(
        _controller.checkTodayReminders(AppLocalizations.of(context)!.close),
      );
    }
  }

  Locale? _loadedLocale;

  @override
  void dispose() {
    _pager.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _edit(DateTime day, {EventItem? event, BuildContext? dialog}) =>
      openEventEditor(
        dialog ?? context,
        isCurrent: () =>
            identical(widget.records.access.active, widget.records.profile),
        builder: (_) => PageCalendarAdd.offline(
          offlineAccount: _controller.account,
          loadOfflineEventsOfDay: (day) =>
              widget.records.readCalendarWindow(day, day),
          saveOffline: _controller.save,
          existingEvent: event,
          initialDate: day,
        ),
        onSaved: (saved) async {
          if (!mounted) return;
          await _goTo(
            event == null ? saved.startDate ?? day : _controller.month,
          );
        },
        closeSource: dialog == null ? null : () => Navigator.pop(dialog),
      );

  Future<void> _openDay(DateTime day) async {
    if (!mounted) return;
    final access = widget.records.access;
    final profile = widget.records.profile;
    final openedMonth = _controller.month;
    bool isCurrent() =>
        mounted &&
        identical(access.active, profile) &&
        profile.validAt(DateTime.now());
    if (!isCurrent()) return;
    bool active() => isCurrent() && _controller.month == openedMonth;
    final events = await loadCalendarDayOrShowRetry(
      context: context,
      isCurrent: active,
      read: () => _controller.readDayForOpen(day),
      onRetry: () {
        if (active()) unawaited(_openDay(day));
      },
    );
    if (!mounted || events == null) return;
    if (events.isEmpty) {
      await _edit(day);
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final memories = ControllerCalendarMemorySelection(
      widget.records.calendarMemoryIds,
    );
    void loadMemoryStatus() => unawaited(
      memories.load({
        for (final event in _controller.eventsOfDay(day))
          if (!event.isHoliday) event.id,
      }),
    );
    loadMemoryStatus();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialog) => WidgetsRouteScope(
          changes: access,
          isCurrent: isCurrent,
          child: ListenableBuilder(
            listenable: _controller,
            builder: (dialog, _) {
              final events = _controller.eventsOfDay(day);
              return CalendarDayDialogFrame(
                date: day,
                count: events.length,
                onClose: () => Navigator.pop(dialog),
                onAdd: () => unawaited(_edit(day, dialog: dialog)),
                eventBuilder: (_, index) {
                  final event = events[index];
                  return CalendarDayCard(
                    key: ValueKey(event.id),
                    event: event,
                    canDelete: !event.isHoliday,
                    offline: true,
                    onCopy: event.isHoliday || widget.onCopy == null
                        ? null
                        : () async {
                            final calendarChanged = await widget.onCopy!(event);
                            if (calendarChanged && mounted) {
                              await _controller.goTo(_controller.month);
                              if (mounted &&
                                  dialog.mounted &&
                                  _controller.error == null) {
                                loadMemoryStatus();
                              }
                            }
                          },
                    onAccounting: event.isHoliday || widget.onAccounting == null
                        ? null
                        : () => unawaited(widget.onAccounting!(event, dialog)),
                    onPoints: event.isHoliday || widget.onPoints == null
                        ? null
                        : () => unawaited(widget.onPoints!(event, dialog)),
                    trailing: event.isHoliday
                        ? null
                        : CalendarDayActionBinding(
                            event: event,
                            memories: memories,
                            isCurrent: () => dialog.mounted && isCurrent(),
                            completing: _controller.isCompleting(event.id),
                            complete: (value) async {
                              try {
                                await _controller.complete(event, value);
                              } catch (_) {
                                if (mounted && dialog.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(loc.eventSaveFailed),
                                    ),
                                  );
                                }
                              }
                            },
                            saveMemory: () =>
                                _copyToMemory(dialog, loc, event, day),
                            alarm: () => editCalendarReminderSettings(
                              context: dialog,
                              event: event,
                              scope: (changes: access, isCurrent: isCurrent),
                              save: (settings) =>
                                  _controller.saveReminderSettings(
                                    event: event,
                                    settings: settings,
                                  ),
                              onSaved: () async {
                                Navigator.pop(dialog);
                                if (mounted) {
                                  await _controller.goTo(_controller.month);
                                }
                              },
                            ),
                            edit: () => unawaited(
                              _edit(day, event: event, dialog: dialog),
                            ),
                          ),
                    onDelete: event.isHoliday
                        ? null
                        : () => _deleteEvent(dialog, event),
                  );
                },
              );
            },
          ),
        ),
      );
    } finally {
      memories.dispose();
    }
  }

  Future<bool> _copyToMemory(
    BuildContext dialog,
    AppLocalizations loc,
    EventItem event,
    DateTime day,
  ) async {
    try {
      final exists = (await widget.records.calendarMemoryIds({
        event.id,
      })).contains(event.id);
      if (!dialog.mounted) return false;
      final confirmed = await confirmCalendarMemorySave(
        eventName: event.name,
        loc: loc,
        isAlreadyAdded: exists,
      );
      if (!dialog.mounted) return false;
      if (!confirmed) return exists;
      await widget.records.addCalendarMemory(
        event.id,
        day,
        replaceExisting: exists,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.memoryAddOk)));
      }
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.eventSaveFailed)));
      }
      return false;
    }
  }

  Future<void> _deleteEvent(BuildContext dialog, EventItem event) async {
    await runEventDeletion(
      dialog,
      name: event.name,
      isCurrent: () =>
          identical(widget.records.access.active, widget.records.profile),
      remove: () => _controller.delete(event),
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final loc = AppLocalizations.of(context)!;
      final month = _controller.month;
      final current = DateTimeCompare.isCurrentMonth(month);
      return Column(
        children: [
          CalendarAppBar(
            monthLabel: loc.localeName == 'zh'
                ? DateFormat('y/M').format(month)
                : DateFormat.yM(loc.localeName).format(month),
            monthColor: current ? Colors.blueAccent : Colors.black,
            onPrevious: () => _step(-1),
            onNext: () => _step(1),
            onToday: () => unawaited(_goTo(DateTime.now())),
            onAdd: () {
              if (!_controller.loading && _controller.error == null) {
                unawaited(_edit(calendarCreationDate(month, DateTime.now())));
              }
            },
            onSharing: null,
            onMonthTap: () => showMonthYearPicker(
              context: context,
              initialDate: month,
              onChanged: _goTo,
            ),
          ),
          Expanded(
            child: CalendarViewport(
              weekdayHeader: WeekDayHeader(isCurrentMonth: current),
              loading: _controller.loading,
              onRetry: _controller.error == null
                  ? null
                  : () => unawaited(_controller.goTo(month)),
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
                  return CalendarMonthRows(
                    key: ValueKey(displayed),
                    weeks: _controller.grid.getWeeks(displayed),
                    buildWeek: (index, week) => CalendarWeekGrid(
                      week: week,
                      displayedMonth: displayed,
                      weekEvents: _controller.grid.eventRowsForWeek(
                        displayed,
                        index,
                      ),
                      onDayPressed: _openDay,
                      eventColor: (_) => Colors.lightBlue,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      );
    },
  );
}
