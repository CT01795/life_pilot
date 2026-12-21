import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_view.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/calendar/widgets_calendar_memory_flow.dart';
import 'package:life_pilot/accounting/accounting_account_navigation.dart';
import 'package:life_pilot/point_record/point_record_account_navigation.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class CalendarEventsDialog extends StatefulWidget {
  final ControllerCalendar controllerCalendar;
  final DateTime date;
  final VoidCallback? onMonthChanged;

  const CalendarEventsDialog({
    super.key,
    required this.controllerCalendar,
    required this.date,
    this.onMonthChanged,
  });

  @override
  State<CalendarEventsDialog> createState() => _CalendarEventsDialogState();
}

class _CalendarEventsDialogState extends State<CalendarEventsDialog> {
  ControllerCalendar get controllerCalendar => widget.controllerCalendar;
  late final bool Function() _isCurrent;
  late final RouteViewScope _routeScope;

  @override
  void initState() {
    super.initState();
    _isCurrent = controllerCalendar.captureCalendarMemoryScope();
    _routeScope = (
      changes: Listenable.merge([controllerCalendar, controllerCalendar.auth]),
      isCurrent: _isCurrent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.date;
    final dateOnly = DateTimeFormatter.dateOnly(date);
    final deviceOnly = controllerCalendar.usesDeviceStorage;
    final pointsAllowed = context.select<ControllerPageMain?, bool>(
      canLinkPointRecord,
    );
    return CalendarDayView(
      date: date,
      changes: controllerCalendar,
      scope: _routeScope,
      offline: deviceOnly,
      weather: deviceOnly
          ? null
          : (changes: controllerCalendar, read: controllerCalendar.getForecast),
      events: () => controllerCalendar.getEventsOfDay(dateOnly),
      readMemories: controllerCalendar.calendarMemoryIds,
      memoryIdForEvent: controllerCalendar.calendarMemoryId,
      canReadMemories: () => controllerCalendar.auth?.isAnonymous == false,
      onAdd: (context) => onAddEventPressed(
        context: context,
        controller: controllerCalendar,
        date: date,
        onMonthChanged: widget.onMonthChanged,
        closeDay: true,
      ),
      actions: (context, event) {
        final isOwnEvent = controllerCalendar.isOwnEvent(event);
        final canEditShared = controllerCalendar.canEditSharedEvent(event);
        return CalendarDayActions(
          ownerColor: controllerCalendar.eventOwnerColor(event),
          sharedBy: !isOwnEvent && !event.isHoliday
              ? event.account ?? ''
              : null,
          delete: controllerCalendar.canDeleteEvent(event)
              ? () => controllerCalendar.deleteEvent(event)
              : null,
          onAccounting: isOwnEvent
              ? () => context.read<ControllerAccountingList>().handleAccounting(
                  context: context,
                  eventId: event.id,
                  eventName: event.name,
                )
              : null,
          onPoints: isOwnEvent && !event.isHoliday && pointsAllowed
              ? () => openAuthorizedLinkedPointRecord(
                  context,
                  eventId: event.id,
                  eventName: event.name,
                  isCurrent: () =>
                      _isCurrent() &&
                      controllerCalendar.auth?.currentAccount != null &&
                      controllerCalendar.isOwnEvent(event),
                )
              : null,
          onCopy: event.isHoliday
              ? null
              : () => copyEventToAnotherPage(
                  context: context,
                  event: event,
                  sourceScope: _routeScope,
                ),
          onOpenMap: deviceOnly ? null : controllerCalendar.onOpenMap,
          onOpenLink: deviceOnly ? null : controllerCalendar.onOpenLink,
          saveMemory:
              !event.isHoliday && controllerCalendar.auth?.isAnonymous == false
              ? () => runCalendarMemorySave(
                  context,
                  eventName: event.name,
                  scope: _routeScope,
                  readExisting: () async =>
                      (await controllerCalendar.calendarMemoryIds({
                        controllerCalendar.calendarMemoryId(event),
                      })).contains(controllerCalendar.calendarMemoryId(event)),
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
          edit: (isOwnEvent || canEditShared) && !event.isHoliday
              ? () => onEditPressed(
                  context: context,
                  controller: controllerCalendar,
                  event: event,
                )
              : null,
        );
      },
    );
  }
}
