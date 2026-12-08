import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_frame.dart';
import 'package:life_pilot/calendar/widgets_calendar_memory_flow.dart';
import 'package:life_pilot/accounting/accounting_account_navigation.dart';
import 'package:life_pilot/point_record/point_record_account_navigation.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/point_record/controller_point_record_list.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_card.dart';
import 'package:life_pilot/calendar/widgets_calendar_trailing.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class CalendarEventsDialog extends StatefulWidget {
  final ControllerCalendar controllerCalendar;
  final DateTime date;
  final AppLocalizations loc;
  final VoidCallback? onMonthChanged;

  const CalendarEventsDialog({
    super.key,
    required this.controllerCalendar,
    required this.date,
    required this.loc,
    this.onMonthChanged,
  });

  @override
  State<CalendarEventsDialog> createState() => _CalendarEventsDialogState();
}

class _CalendarEventsDialogState extends State<CalendarEventsDialog> {
  ControllerCalendar get controllerCalendar => widget.controllerCalendar;
  late final bool Function() _isCurrent;
  RouteViewScope? _routeScope;
  late final _memories = ControllerCalendarMemorySelection(
    controllerCalendar.calendarMemoryIds,
  );

  @override
  void initState() {
    super.initState();
    _isCurrent = controllerCalendar.captureCalendarMemoryScope();
    final auth = controllerCalendar.auth;
    if (auth != null) _routeScope = (changes: auth, isCurrent: _isCurrent);
    controllerCalendar.addListener(_loadMemoryStatuses);
    _loadMemoryStatuses();
  }

  void _loadMemoryStatuses() {
    if (!_isCurrent() || controllerCalendar.auth?.isAnonymous != false) return;
    final events = controllerCalendar.getEventsOfDay(
      DateTimeFormatter.dateOnly(widget.date),
    );
    unawaited(
      _memories.load({
        for (final event in events)
          if (!event.isHoliday) event.id,
      }),
    );
  }

  @override
  void dispose() {
    controllerCalendar.removeListener(_loadMemoryStatuses);
    _memories.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final day = ListenableBuilder(
      listenable: controllerCalendar,
      builder: (context, _) => _buildDay(context),
    );
    final scope = _routeScope;
    return scope == null
        ? day
        : WidgetsRouteScope(
            changes: scope.changes,
            isCurrent: scope.isCurrent,
            child: day,
          );
  }

  Future<void> _complete(EventItem event, bool value) async {
    if (!mounted || !_isCurrent()) return;
    try {
      await controllerCalendar.setCompleted(event, value);
    } catch (_) {
      if (mounted && _isCurrent()) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(widget.loc.eventSaveFailed)));
      }
    }
  }

  Widget _buildDay(BuildContext context) {
    final date = widget.date;
    final loc = widget.loc;
    final tableName = TableNames.calendarEvents;
    final dateOnly = DateTimeFormatter.dateOnly(date);
    // 每次build時都重新抓當天事件，確保資料最新
    final updatedEventsOfDay = controllerCalendar.getEventsOfDay(dateOnly);
    return CalendarDayDialogFrame(
      date: date,
      count: updatedEventsOfDay.length,
      onAdd: () => onAddEventPressed(
        context: context,
        controller: controllerCalendar,
        date: date,
        onMonthChanged: widget.onMonthChanged,
        closeDay: true,
      ),
      onClose: () => Navigator.pop(context),
      eventBuilder: (context, index) {
        final event = updatedEventsOfDay[index];
        final isOwnEvent = controllerCalendar.isOwnEvent(event);
        return CalendarDayCard(
          key: ValueKey(event.id),
          event: event,
          canDelete: controllerCalendar.canDelete(account: event.account ?? ''),
          ownerColor: controllerCalendar.eventOwnerColor(event),
          sharedBy: !isOwnEvent && !event.isHoliday
              ? event.account ?? ''
              : null,
          onDelete: event.isHoliday || !isOwnEvent
              ? null
              : () async {
                  await onDeletePressed(
                    context: context,
                    controller: controllerCalendar,
                    event: event,
                    loc: loc,
                    isCurrent: _isCurrent,
                  );
                },
          onAccounting: isOwnEvent
              ? () => context.read<ControllerAccountingList>().handleAccounting(
                  context: context,
                  eventId: event.id,
                  eventName: event.name,
                )
              : null,
          onPoints: isOwnEvent
              ? () =>
                    context.read<ControllerPointRecordList>().handlePointRecord(
                      context: context,
                      eventId: event.id,
                      eventName: event.name,
                    )
              : null,
          onCopy: event.isHoliday
              ? null
              : () => copyEventToAnotherPage(
                  context: context,
                  event: event,
                  sourceTableName: tableName,
                ),
          onOpenMap: controllerCalendar.onOpenMap,
          onOpenLink: controllerCalendar.onOpenLink,
          trailing: CalendarDayActionBinding(
            event: event,
            memories: _memories,
            isCurrent: _isCurrent,
            saveMemory:
                !event.isHoliday &&
                    controllerCalendar.auth?.isAnonymous == false
                ? () => runCalendarMemorySave(
                    context,
                    eventName: event.name,
                    loc: loc,
                    isCurrent: _isCurrent,
                    readExisting: () async =>
                        (await controllerCalendar.calendarMemoryIds({
                          event.id,
                        })).contains(event.id),
                    save: (replace) async =>
                        await controllerCalendar.saveCalendarMemory(
                          replace,
                          event,
                          dateOnly,
                        ) !=
                        null,
                  )
                : null,
            alarm: isOwnEvent && !event.isHoliday
                ? () => editCalendarReminderSettings(
                    context: context,
                    event: event,
                    scope: _routeScope,
                    save: (settings) => controllerCalendar.saveReminderSettings(
                      event: event,
                      settings: settings,
                    ),
                  )
                : null,
            edit: isOwnEvent
                ? () => onEditPressed(
                    context: context,
                    controller: controllerCalendar,
                    event: event,
                  )
                : null,
            complete:
                isOwnEvent &&
                    !event.isHoliday &&
                    controllerCalendar.auth?.isAnonymous == false
                ? (value) => unawaited(_complete(event, value))
                : null,
            completing: controllerCalendar.isCompleting(event.id),
          ),
        );
      },
    );
  }
}
