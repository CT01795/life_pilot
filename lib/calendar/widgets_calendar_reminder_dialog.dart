import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_event_note.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/widgets_calendar_repeat_dialog.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<CalendarReminderSettings?> showCalendarReminderDialog(
  BuildContext context, {
  required EventItem event,
  required RouteViewScope scope,
}) => showProtectedDialog<CalendarReminderSettings>(
  context: context,
  scope: scope,
  builder: (_) => _CalendarReminderDialog(event: event, scope: scope),
);

/// A draft only: nothing changes until the caller receives a confirmed value.
class _CalendarReminderDialog extends StatefulWidget {
  const _CalendarReminderDialog({required this.event, required this.scope});

  final EventItem event;
  final RouteViewScope scope;

  @override
  State<_CalendarReminderDialog> createState() =>
      _CalendarReminderDialogState();
}

class _CalendarReminderDialogState extends State<_CalendarReminderDialog> {
  late CalendarRepeatRule _repeat = widget.event.repeatOptions;
  late final Set<CalendarReminderOption> _reminders = {
    ...widget.event.reminderOptions,
  };

  Future<void> _editRepeat() async {
    final route = ModalRoute.of(context);
    final rule = await showCalendarRepeatDialog(
      context: context,
      start: widget.event.startDate,
      rule: _repeat,
      scope: widget.scope,
    );
    if (rule != null &&
        mounted &&
        widget.scope.isCurrent() &&
        route?.isCurrent != false) {
      setState(() => _repeat = rule);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final sage = DashboardNotebookTone.sage.accent(context);
    final clay = DashboardNotebookTone.clay.accent(context);
    const radius = BorderRadius.all(Radius.circular(12));
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      scrollable: true,
      title: Text(loc.alarmDialogTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            WidgetsCalendarEventNote(event: widget.event, color: clay),
            const SizedBox(height: 10),
            CalendarRepeatSettingTile(rule: _repeat, onTap: _editRepeat),
            const SizedBox(height: 10),
            Text(loc.reminderOptions, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            ListTile(
              shape: const RoundedRectangleBorder(borderRadius: radius),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              selected: _reminders.isEmpty,
              selectedColor: sage,
              selectedTileColor: sage.withValues(alpha: .12),
              leading: const Icon(Icons.notifications_off_outlined),
              title: Text(loc.alarmNoReminder),
              trailing: _reminders.isEmpty ? const Icon(Icons.check) : null,
              onTap: () => setState(_reminders.clear),
            ),
            for (final option in CalendarReminderOption.values)
              CheckboxListTile(
                shape: const RoundedRectangleBorder(borderRadius: radius),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                title: Text(option.label(loc)),
                selected: _reminders.contains(option),
                selectedTileColor: sage.withValues(alpha: .12),
                activeColor: sage,
                value: _reminders.contains(option),
                onChanged: (value) => setState(() {
                  if (value == true) {
                    _reminders.add(option);
                  } else {
                    _reminders.remove(option);
                  }
                }),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!widget.scope.isCurrent()) return;
            Navigator.pop(context, (
              repeat: _repeat,
              reminders: _reminders.toList(growable: false),
            ));
          },
          child: Text(loc.confirm),
        ),
      ],
    );
  }
}
