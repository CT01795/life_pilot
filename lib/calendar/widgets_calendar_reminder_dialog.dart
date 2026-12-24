import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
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
            _ReminderEventNote(event: widget.event, color: clay),
            const SizedBox(height: 10),
            MenuAnchor(
              builder: (_, menu, _) => ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const RoundedRectangleBorder(borderRadius: radius),
                leading: Icon(Icons.repeat_rounded, color: sage),
                title: Text(loc.repeatOptions),
                subtitle: Text(_repeat.label(loc)),
                trailing: const Icon(Icons.expand_more),
                onTap: () {
                  if (!widget.scope.isCurrent()) return;
                  if (menu.isOpen) {
                    menu.close();
                  } else {
                    menu.open();
                  }
                },
              ),
              menuChildren: [
                for (final repeat in CalendarRepeatRule.values)
                  MenuItemButton(
                    leadingIcon: Icon(
                      _repeat == repeat
                          ? Icons.check
                          : Icons.radio_button_unchecked,
                    ),
                    onPressed: () {
                      if (widget.scope.isCurrent()) {
                        setState(() => _repeat = repeat);
                      }
                    },
                    child: Text(repeat.label(loc)),
                  ),
              ],
            ),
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

class _ReminderEventNote extends StatelessWidget {
  const _ReminderEventNote({required this.event, required this.color});

  final EventItem event;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final dates = DateFormat.yMMMd(loc.localeName);
    final start = event.startDate ?? event.endDate;
    final end = event.endDate;
    String? time(TimeOfDay? time) => time?.format(context);
    String stamp(DateTime day, TimeOfDay? value) =>
        [dates.format(day), ?time(value)].join(' ');
    final dateLabel = switch (start) {
      null => [
        loc.ledgerUndated,
        ?time(event.startTime),
        ?time(event.endTime),
      ].join(' · '),
      final day when end != null && !DateUtils.isSameDay(day, end) =>
        '${stamp(day, event.startTime)} – ${stamp(end, event.endTime)}',
      final day => [
        dates.format(day),
        if (event.startTime != null || event.endTime != null)
          [?time(event.startTime), ?time(event.endTime)].join(' – '),
      ].join(' · '),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_outlined, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(dateLabel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
