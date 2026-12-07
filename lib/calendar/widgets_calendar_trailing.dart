import 'package:flutter/material.dart';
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

class CalendarDayActionBinding extends StatelessWidget {
  const CalendarDayActionBinding({
    super.key,
    required this.event,
    required this.memories,
    required this.completing,
    required this.isCurrent,
    this.complete,
    this.saveMemory,
    this.alarm,
    this.edit,
  });

  final EventItem event;
  final ControllerCalendarMemorySelection memories;
  final bool completing;
  final bool Function() isCurrent;
  final ValueChanged<bool>? complete;
  final Future<bool> Function()? saveMemory;
  final VoidCallback? alarm, edit;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: memories,
    builder: (_, _) => CalendarDayActions(
      completed: event.isCompleted,
      completing: completing,
      complete: complete,
      memorySelected: memories.added(event.id),
      savingMemory: memories.busy(event.id),
      memory: saveMemory == null
          ? null
          : (checked) async {
              if (!isCurrent()) return;
              try {
                await memories.setSelected(event.id, checked, saveMemory!);
              } catch (_) {
                if (context.mounted && isCurrent()) {
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.eventSaveFailed,
                      ),
                    ),
                  );
                }
              }
            },
      hasAlarm: event.reminderOptions.isNotEmpty,
      alarm: alarm,
      edit: edit,
    ),
  );
}
