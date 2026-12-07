import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';

/// Presentation only: the day dialog decides what can be edited and saved.
class CalendarDayActions extends StatelessWidget {
  const CalendarDayActions({
    super.key,
    this.complete,
    this.completed = false,
    this.completing = false,
    this.memory,
    this.memorySelected = false,
    this.savingMemory = false,
    this.alarm,
    this.hasAlarm = false,
    this.edit,
  });

  final ValueChanged<bool>? complete, memory;
  final VoidCallback? alarm, edit;
  final bool completed, completing, memorySelected, savingMemory, hasAlarm;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (complete != null)
          Tooltip(
            message: loc.eventCompleted,
            child: Checkbox(
              value: completed,
              onChanged: completing
                  ? null
                  : (value) => complete!(value ?? false),
            ),
          ),
        if (memory != null)
          Tooltip(
            message: loc.addToMemoryHint,
            child: Checkbox(
              value: memorySelected,
              onChanged: savingMemory
                  ? null
                  : (value) => memory!(value ?? false),
            ),
          ),
        if (alarm != null)
          IconButton(
            icon: Icon(
              hasAlarm ? Icons.alarm_on_rounded : Icons.alarm_rounded,
              color: hasAlarm ? Colors.blue : null,
            ),
            tooltip: loc.setAlarm,
            onPressed: alarm,
          ),
        if (edit != null)
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: loc.edit,
            onPressed: edit,
          ),
      ],
    );
  }
}

Widget widgetsCalendarTrailing({
  required BuildContext context,
  required ControllerCalendar controllerCalendar,
  required EventItem event,
  required DateTime selectedDate,
  required ControllerCalendarMemorySelection memories,
  required bool Function() isCurrent,
  ValueChanged<bool>? complete,
  bool completing = false,
}) {
  final loc = AppLocalizations.of(context)!;
  final auth = controllerCalendar.auth;
  final owned = controllerCalendar.isOwnEvent(event);
  Widget actions(bool selected, bool saving, ValueChanged<bool>? memory) =>
      CalendarDayActions(
        complete: complete,
        completed: event.isCompleted,
        completing: completing,
        memorySelected: selected,
        savingMemory: saving,
        memory: memory,
        alarm: !event.isHoliday && owned
            ? () => onAlarmPressed(
                context: context,
                controller: controllerCalendar,
                event: event,
              )
            : null,
        hasAlarm: event.reminderOptions.isNotEmpty,
        edit: owned
            ? () => onEditPressed(
                context: context,
                controller: controllerCalendar,
                event: event,
              )
            : null,
      );
  if (auth == null || auth.isAnonymous || event.isHoliday) {
    return actions(false, false, null);
  }
  return ListenableBuilder(
    listenable: memories,
    builder: (_, _) => actions(
      memories.added(event.id),
      memories.busy(event.id),
      (value) async {
        if (!isCurrent()) return;
        if (!value) {
          memories.uncheck(event.id);
          return;
        }
        try {
          await memories.add(
            event.id,
            () => addCalendarEventToMemory(
              context: context,
              controller: controllerCalendar,
              event: event,
              loc: loc,
              selectedDate: selectedDate,
              isCurrent: isCurrent,
            ),
          );
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(loc.eventSaveFailed)));
          }
        }
      },
    ),
  );
}
