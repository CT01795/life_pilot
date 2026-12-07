import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_frame.dart';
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
import 'package:life_pilot/calendar/widgets_calendar_card.dart';
import 'package:life_pilot/calendar/widgets_calendar_trailing.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:provider/provider.dart';

class CalendarEventsDialog extends StatefulWidget {
  final ControllerCalendar controllerCalendar;
  final DateTime date;
  final AppLocalizations loc;

  const CalendarEventsDialog({
    super.key,
    required this.controllerCalendar,
    required this.date,
    required this.loc,
  });

  @override
  State<CalendarEventsDialog> createState() => _CalendarEventsDialogState();
}

class _CalendarEventsDialogState extends State<CalendarEventsDialog> {
  ControllerCalendar get controllerCalendar => widget.controllerCalendar;
  late final bool Function() _isCurrent;
  late final _memories = ControllerCalendarMemorySelection(
    controllerCalendar.calendarMemoryIds,
  );

  @override
  void initState() {
    super.initState();
    _isCurrent = controllerCalendar.captureCalendarMemoryScope();
    final auth = controllerCalendar.auth;
    if (auth == null || auth.isAnonymous) return;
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
    _memories.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controllerCalendar,
    builder: (context, _) => _buildDay(context),
  );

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
      ),
      onClose: () => Navigator.pop(context, false),
      eventBuilder: (context, index) {
        final event = updatedEventsOfDay[index];
        final eventViewModel = EventViewModel.buildEventViewModel(
          event: event,
          parentLocation: '',
          canDelete: controllerCalendar.canDelete(account: event.account ?? ''),
          showSubEvents: true,
          loc: loc,
          tableName: tableName,
        );

        final isOwnEvent = controllerCalendar.isOwnEvent(event);
        return DecoratedBox(
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(
                color: event.isHoliday
                    ? Colors.transparent
                    : controllerCalendar.eventOwnerColor(event),
                width: 5,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isOwnEvent && !event.isHoliday)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 16),
                      Gaps.w8,
                      Expanded(
                        child: Text(
                          loc.calendarSharedBy(event.account ?? ''),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              WidgetsCalendarCard(
                key: ValueKey(event.id),
                eventViewModel: eventViewModel,
                onTap: () => Navigator.pop(context),
                onDelete: event.isHoliday || !isOwnEvent
                    ? null
                    : () async {
                        await onDeletePressed(
                          context: context,
                          controller: controllerCalendar,
                          event: event,
                          loc: loc,
                        );
                      },
                onAccounting: isOwnEvent
                    ? () => context
                          .read<ControllerAccountingList>()
                          .handleAccounting(context: context, eventId: event.id)
                    : null,
                onPoints: isOwnEvent
                    ? () => context
                          .read<ControllerPointRecordList>()
                          .handlePointRecord(
                            context: context,
                            eventId: event.id,
                          )
                    : null,
                onCopy: event.isHoliday
                    ? null
                    : () => copyEventToAnotherPage(
                        context: context,
                        event: event,
                        sourceTableName: tableName,
                      ),
                onOpenMap: () => controllerCalendar.onOpenMap(eventViewModel),
                onOpenLink: () => controllerCalendar.onOpenLink(eventViewModel),
                trailing: widgetsCalendarTrailing(
                  context: context,
                  controllerCalendar: controllerCalendar,
                  event: event,
                  selectedDate: dateOnly,
                  memories: _memories,
                  isCurrent: _isCurrent,
                  complete:
                      isOwnEvent &&
                          !event.isHoliday &&
                          controllerCalendar.auth?.isAnonymous == false
                      ? (value) => unawaited(_complete(event, value))
                      : null,
                  completing: controllerCalendar.isCompleting(event.id),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
