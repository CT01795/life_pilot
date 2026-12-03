import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_frame.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/controller_offline_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart'
    show showAlarmSettingsDialog;
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_card.dart';
import 'package:life_pilot/calendar/widgets_calendar_trailing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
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
  final Future<void> Function(EventItem)? onCopy, onAccounting, onPoints;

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
  late final _pager = PageController(
    initialPage: _pageOf(_controller.month),
    keepPage: false,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_loadedLocale == locale) return;
    _loadedLocale = locale;
    _controller.locale = locale;
    unawaited(_controller.goTo(_controller.month));
  }

  Locale? _loadedLocale;

  @override
  void dispose() {
    _pager.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _edit(DateTime day, [EventItem? event]) async {
    final saved = await Navigator.of(context).push<EventItem>(
      MaterialPageRoute(
        builder: (_) => PageCalendarAdd.offline(
          offlineAccount: _controller.account,
          loadOfflineEventsOfDay: (day) =>
              widget.records.readCalendarWindow(day, day),
          saveOffline: _controller.save,
          existingEvent: event,
          initialDate: day,
        ),
      ),
    );
    if (saved != null && mounted) await _controller.goTo(_controller.month);
  }

  Future<void> _openDay(DateTime day) async {
    if (!mounted || _controller.loading || _controller.error != null) return;
    final events = _controller.eventsOfDay(day).toList();
    if (events.isEmpty) {
      await _edit(day);
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final selectedForMemory = <String>{};
    final copying = <String>{};
    final completing = <String>{};
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => CalendarDayDialogFrame(
          date: day,
          count: events.length,
          onClose: () => Navigator.pop(dialog),
          onAdd: () {
            Navigator.pop(dialog);
            unawaited(_edit(day));
          },
          eventBuilder: (_, index) {
            final event = events[index];
            return WidgetsCalendarCard(
              eventViewModel: EventViewModel.buildEventViewModel(
                event: event,
                parentLocation: '',
                canDelete: !event.isHoliday,
                showSubEvents: true,
                loc: loc,
                tableName: TableNames.calendarEvents,
              ),
              tableName: TableNames.calendarEvents,
              offline: true,
              onOpenLink: null,
              onOpenMap: null,
              onCopy: event.isHoliday || widget.onCopy == null
                  ? null
                  : () async {
                      Navigator.pop(dialog);
                      await widget.onCopy!(event);
                      if (mounted) {
                        await _controller.goTo(_controller.month);
                      }
                    },
              onAccounting: event.isHoliday || widget.onAccounting == null
                  ? null
                  : () {
                      Navigator.pop(dialog);
                      unawaited(widget.onAccounting!(event));
                    },
              onPoints: event.isHoliday || widget.onPoints == null
                  ? null
                  : () {
                      Navigator.pop(dialog);
                      unawaited(widget.onPoints!(event));
                    },
              trailing: event.isHoliday
                  ? null
                  : CalendarDayActions(
                      completed: event.isCompleted,
                      completing: completing.contains(event.id),
                      complete: (value) async {
                        if (!completing.add(event.id)) return;
                        update(() {});
                        try {
                          await _controller.complete(event, value);
                          if (dialog.mounted) {
                            update(
                              () => events[index] = event.copyWith(
                                newIsCompleted: value,
                              ),
                            );
                          }
                        } catch (_) {
                          if (mounted && dialog.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(loc.eventSaveFailed)),
                            );
                          }
                        } finally {
                          if (dialog.mounted) {
                            update(() => completing.remove(event.id));
                          }
                        }
                      },
                      memorySelected: selectedForMemory.contains(event.id),
                      savingMemory: copying.contains(event.id),
                      memory: (checked) async {
                        if (!checked) {
                          update(() => selectedForMemory.remove(event.id));
                          return;
                        }
                        if (!copying.add(event.id)) return;
                        update(() {});
                        try {
                          if (await _copyToMemory(dialog, loc, event, day) &&
                              dialog.mounted) {
                            update(() => selectedForMemory.add(event.id));
                          }
                        } finally {
                          if (dialog.mounted) {
                            update(() => copying.remove(event.id));
                          }
                        }
                      },
                      hasAlarm: event.reminderOptions.isNotEmpty,
                      alarm: () async {
                        final result = await showAlarmSettingsDialog(
                          dialog,
                          event,
                          loc,
                        );
                        if (!dialog.mounted || result == null) return;
                        final reminders =
                            result['reminders'] as List<CalendarReminderOption>;
                        await _changeDay(
                          dialog,
                          () => _controller.save(
                            event.copyWith(
                              newReminderOptions: reminders,
                              newRepeatOptions:
                                  result['repeat'] as CalendarRepeatRule,
                            ),
                            isNew: false,
                          ),
                        );
                      },
                      edit: () {
                        Navigator.pop(dialog);
                        unawaited(_edit(day, event));
                      },
                    ),
              onDelete: event.isHoliday
                  ? null
                  : () async {
                      final confirm = await showConfirmationDialog(
                        content: '${loc.eventDelete}「${event.name}」？',
                        confirmText: loc.delete,
                        cancelText: loc.cancel,
                      );
                      if (confirm && dialog.mounted) {
                        await _changeDay(
                          dialog,
                          () => _controller.delete(event),
                        );
                      }
                    },
            );
          },
        ),
      ),
    );
  }

  Future<bool> _copyToMemory(
    BuildContext dialog,
    AppLocalizations loc,
    EventItem event,
    DateTime day,
  ) async {
    try {
      final exists = await widget.records.hasCalendarMemory(event.id);
      if (!dialog.mounted) return false;
      final confirmed = await showConfirmationDialog(
        content: exists
            ? loc.memoryAddError
            : '${loc.memoryAdd}「${event.name}」？',
        confirmText: loc.confirm,
        cancelText: loc.cancel,
      );
      if (!confirmed || !dialog.mounted) return false;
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

  Future<void> _changeDay(
    BuildContext dialog,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      if (dialog.mounted) Navigator.pop(dialog);
      if (mounted) await _controller.goTo(_controller.month);
    } catch (_) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.eventSaveFailed)));
    }
  }

  Future<void> _goTo(DateTime day) {
    final load = _controller.goTo(day);
    final page = _pageOf(day);
    if (_pager.hasClients && _pager.page?.round() != page) {
      _pager.jumpToPage(page);
    }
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
                unawaited(_edit(current ? DateTime.now() : month));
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
