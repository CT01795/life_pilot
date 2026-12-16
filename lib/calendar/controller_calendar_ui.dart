import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_events_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';

RouteViewScope _calendarEditorScope(ControllerCalendar controller) => (
  changes: Listenable.merge([controller, controller.auth]),
  isCurrent: controller.captureCalendarMemoryScope(),
);

Future<void> onAddEventPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required DateTime date,
  VoidCallback? onMonthChanged,
  bool closeDay = false,
}) => openCalendarEditor(
  context,
  isCurrent: controller.captureCalendarMemoryScope(),
  scope: _calendarEditorScope(controller),
  isNew: true,
  visibleMonth: () => controller.currentMonth,
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: null,
    initialDate: date,
  ),
  onSaved: (saved, destination) async {
    await controller.addEvent(saved, stayOnCurrentMonth: destination == null);
    if (context.mounted) onMonthChanged?.call();
  },
  fromDayDialog: closeDay,
);

Future<void> onEditPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
}) => openCalendarEditor(
  context,
  isCurrent: controller.captureCalendarMemoryScope(),
  scope: _calendarEditorScope(controller),
  isNew: false,
  visibleMonth: () => controller.currentMonth,
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: event.copyWith(),
  ),
  onSaved: (saved, _) =>
      controller.onEditEvent(event: event, updatedEvent: saved),
  fromDayDialog: true,
);

Future<void> onDeletePressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
  required AppLocalizations loc,
  bool Function()? isCurrent,
}) async {
  await runEventDeletion(
    context,
    name: event.name,
    strings: loc,
    isCurrent: isCurrent,
    remove: () => controller.deleteEvent(event),
  );
}

Future<void> editCalendarReminderSettings({
  required BuildContext context,
  required EventItem event,
  required Future<CalendarReminderSaveResult> Function(CalendarReminderSettings)
  save,
  RouteViewScope? scope,
}) async {
  if (scope?.isCurrent() == false) return;
  final loc = AppLocalizations.of(context)!;
  final settings = await _showAlarmSettingsDialog(context, event, loc, scope);
  bool isCurrent() =>
      context.mounted &&
      scope?.isCurrent() != false &&
      ModalRoute.of(context)?.isCurrent == true;
  if (settings == null || !isCurrent()) return;
  final result = await save(settings);
  if (!isCurrent()) return;
  final message = !result.settingsSaved
      ? loc.alarmUpdateFailed
      : !result.deviceUpdated
      ? loc.alarmSettingsSavedDeviceNotUpdated
      : settings.reminders.isEmpty
      ? loc.cancelAlarm
      : '${loc.setAlarm} ${settings.reminders.map((r) => r.label(loc)).join(", ")}';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<CalendarReminderSettings?> _showAlarmSettingsDialog(
  BuildContext context,
  EventItem event,
  AppLocalizations loc,
  RouteViewScope? scope,
) async {
  final repeatOptions = CalendarRepeatRule.values;
  final reminderOptions = CalendarReminderOption.values;

  CalendarRepeatRule selectedRepeat = event.repeatOptions;
  Set<CalendarReminderOption> selectedReminders = {...event.reminderOptions};

  final result = await showDialog<CalendarReminderSettings>(
    context: context,
    barrierDismissible: true,
    builder: (_) {
      final dialog = AlertDialog(
        //title: Text(loc.set_alarm),
        content: StatefulBuilder(
          builder: (context, setState) {
            return SizedBox(
              width: MediaQuery.sizeOf(context).width.clamp(0, 420).toDouble(),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, // ⬅️ 靠左對齊
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      // 重複頻率單選
                      children: [
                        Text(
                          loc.repeatOptions,
                          style: TextStyle(color: Colors.black54),
                        ), // 你可以加翻譯關鍵字
                        Gaps.w16,
                        Expanded(
                          child: DropdownButtonFormField<CalendarRepeatRule>(
                            initialValue: selectedRepeat,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  selectedRepeat = value;
                                });
                              }
                            },
                            items: repeatOptions
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r,
                                    child: Text(r.label(loc)),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                    Gaps.h4,
                    // 提醒時間多選
                    Text(
                      loc.reminderOptions,
                      style: TextStyle(color: Colors.black54),
                    ), // 你可以加翻譯關鍵字
                    ...reminderOptions.map((option) {
                      final checked = selectedReminders.contains(option);
                      return Row(
                        children: [
                          Checkbox(
                            value: checked,
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  selectedReminders.add(option);
                                } else {
                                  selectedReminders.remove(option);
                                }
                              });
                            },
                          ),
                          Expanded(child: Text(option.label(loc))), // ⬅️ 保證文字不擠
                        ],
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, (
                repeat: selectedRepeat,
                reminders: selectedReminders.toList(growable: false),
              ));
            },
            child: Text(loc.confirm),
          ),
        ],
      );
      return scope == null
          ? dialog
          : WidgetsRouteScope(
              changes: scope.changes,
              isCurrent: scope.isCurrent,
              child: dialog,
            );
    },
  );
  return result;
}

Future<void> runCalendarDayOpen({
  required BuildContext context,
  required bool Function() Function() begin,
  required Future<List<EventItem>?> Function() read,
  required Future<void> Function() onEmpty,
  required Future<void> Function(List<EventItem>) onEvents,
}) async {
  if (!context.mounted) return;
  final isCurrent = begin();
  if (!isCurrent()) return;
  List<EventItem>? events;
  try {
    events = await read();
  } catch (_) {
    if (!context.mounted || !isCurrent()) return;
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(loc.dashboardLoadFailed),
        action: SnackBarAction(
          label: loc.retry,
          onPressed: () {
            if (!context.mounted || !isCurrent()) return;
            unawaited(
              runCalendarDayOpen(
                context: context,
                begin: begin,
                read: read,
                onEmpty: onEmpty,
                onEvents: onEvents,
              ),
            );
          },
        ),
      ),
    );
    return;
  }
  if (!context.mounted || !isCurrent() || events == null) return;
  if (events.isEmpty) {
    await onEmpty();
  } else {
    await onEvents(events);
  }
}

Future<void> openDayDialog(
  BuildContext context,
  ControllerCalendar controller,
  DateTime date, {
  VoidCallback? onMonthChanged,
}) async {
  final dateOnly = DateTimeFormatter.dateOnly(date);

  await runCalendarDayOpen(
    context: context,
    begin: controller.beginDayOpen,
    read: () => controller.readDayForOpen(dateOnly),
    onEmpty: () => onAddEventPressed(
      context: context,
      controller: controller,
      date: date,
      onMonthChanged: onMonthChanged,
    ),
    onEvents: (events) async {
      unawaited(controller.preloadWeatherForDay(events));
      await showDialog<void>(
        context: context,
        builder: (_) => CalendarEventsDialog(
          controllerCalendar: controller,
          date: date,
          onMonthChanged: onMonthChanged,
        ),
      );
    },
  );
}
