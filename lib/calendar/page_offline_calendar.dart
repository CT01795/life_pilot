import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_frame.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/controller_offline_calendar.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart'
    show editCalendarReminderSettings;
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_card.dart';
import 'package:life_pilot/calendar/widgets_calendar_trailing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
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
  final Future<bool> Function(EventItem)? onCopy;
  final Future<void> Function(EventItem)? onAccounting, onPoints;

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
      openCalendarEditor(
        dialog ?? context,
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
        closeDay: dialog == null ? null : () => Navigator.pop(dialog),
      );

  Future<void> _openDay(DateTime day) async {
    if (!mounted || _controller.loading || _controller.error != null) return;
    final events = _controller.eventsOfDay(day).toList();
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
        for (final event in events)
          if (!event.isHoliday) event.id,
      }),
    );
    loadMemoryStatus();
    final completing = <String>{};
    try {
      await showDialog<void>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (dialog, update) => CalendarDayDialogFrame(
            date: day,
            count: events.length,
            onClose: () => Navigator.pop(dialog),
            onAdd: () => unawaited(_edit(day, dialog: dialog)),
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
                        final calendarChanged = await widget.onCopy!(event);
                        if (calendarChanged && mounted) {
                          await _controller.goTo(_controller.month);
                          if (mounted &&
                              dialog.mounted &&
                              _controller.error == null) {
                            update(() {
                              events
                                ..clear()
                                ..addAll(_controller.eventsOfDay(day));
                            });
                            loadMemoryStatus();
                          }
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
                    : ListenableBuilder(
                        listenable: memories,
                        builder: (_, _) => CalendarDayActions(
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
                          memorySelected: memories.added(event.id),
                          savingMemory: memories.busy(event.id),
                          memory: (checked) {
                            if (!checked) {
                              memories.uncheck(event.id);
                              return;
                            }
                            unawaited(
                              memories.add(
                                event.id,
                                () => _copyToMemory(dialog, loc, event, day),
                              ),
                            );
                          },
                          hasAlarm: event.reminderOptions.isNotEmpty,
                          alarm: () => editCalendarReminderSettings(
                            context: dialog,
                            event: event,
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
      final confirmed = await showConfirmationDialog(
        content: exists
            ? loc.memoryAddError
            : '${loc.memoryAdd}「${event.name}」？',
        confirmText: loc.confirm,
        cancelText: loc.cancel,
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
