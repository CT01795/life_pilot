import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_events_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_read_feedback.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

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
  scope: _calendarEditorScope(controller),
  createdMonthNavigation: (
    visibleMonth: () => controller.currentMonth,
    goTo: (destination) async {
      final current = controller.captureCalendarMemoryScope();
      await controller.goToMonth(month: destination);
      if (context.mounted && current()) onMonthChanged?.call();
    },
  ),
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: null,
    initialDate: date,
  ),
  fromDayDialog: closeDay,
);

Future<void> onEditPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
}) => openCalendarEditor(
  context,
  scope: _calendarEditorScope(controller),
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: event.copyWith(),
  ),
  fromDayDialog: true,
);

Future<void> editCalendarReminderSettings({
  required BuildContext context,
  required EventItem event,
  required Future<CalendarReminderSaveResult> Function(CalendarReminderSettings)
  save,
  required RouteViewScope scope,
}) async {
  if (!context.mounted || !scope.isCurrent()) return;
  final settings = await _showAlarmSettingsDialog(context, event, scope);
  bool isCurrent() =>
      context.mounted &&
      scope.isCurrent() &&
      ModalRoute.of(context)?.isCurrent == true;
  if (settings == null || !isCurrent()) return;
  final result = await save(settings);
  if (!context.mounted || !isCurrent()) return;
  final loc = AppLocalizations.of(context)!;
  final success = settings.reminders.isEmpty
      ? loc.cancelAlarm
      : '${loc.setAlarm} ${settings.reminders.map((r) => r.label(loc)).join(", ")}';
  final retry = result.retryDeviceUpdate;
  void show(bool updated) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          !result.settingsSaved
              ? loc.alarmUpdateFailed
              : updated
              ? success
              : loc.alarmSettingsSavedDeviceNotUpdated,
        ),
        action: !updated && retry != null
            ? SnackBarAction(
                label: loc.retry,
                onPressed: () async {
                  if (!isCurrent()) return;
                  final retried = await retry();
                  if (retried != null && isCurrent()) show(retried);
                },
              )
            : null,
      ),
    );
  }

  show(result.deviceUpdated);
}

Future<CalendarReminderSettings?> _showAlarmSettingsDialog(
  BuildContext context,
  EventItem event,
  RouteViewScope scope,
) {
  final repeatOptions = CalendarRepeatRule.values;
  final reminderOptions = CalendarReminderOption.values;

  CalendarRepeatRule selectedRepeat = event.repeatOptions;
  Set<CalendarReminderOption> selectedReminders = {...event.reminderOptions};

  return showProtectedDialog<CalendarReminderSettings>(
    context: context,
    scope: scope,
    builder: (dialog) {
      final loc = AppLocalizations.of(dialog)!;
      return AlertDialog(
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
            onPressed: () => Navigator.pop(dialog),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialog, (
                repeat: selectedRepeat,
                reminders: selectedReminders.toList(growable: false),
              ));
            },
            child: Text(loc.confirm),
          ),
        ],
      );
    },
  );
}

Future<void> runCalendarDayOpen({
  required BuildContext context,
  required bool Function() Function() begin,
  required Listenable changes,
  required Future<List<EventItem>?> Function() read,
  required Future<void> Function() onEmpty,
  required Future<void> Function(List<EventItem>) onEvents,
}) async {
  if (!context.mounted) return;
  final sourceIsCurrent = CalendarDayReadFeedback.captureSource(context);
  if (!sourceIsCurrent()) return;
  final request = begin();
  bool isCurrent() => sourceIsCurrent() && request();
  if (!isCurrent()) return;
  List<EventItem>? events;
  try {
    events = await read();
  } catch (_) {
    if (!isCurrent()) return;
    CalendarDayReadFeedback.show(
      context,
      scope: (changes: changes, isCurrent: isCurrent),
      retry: () {
        if (!isCurrent()) return;
        unawaited(
          runCalendarDayOpen(
            context: context,
            begin: begin,
            changes: changes,
            read: read,
            onEmpty: onEmpty,
            onEvents: onEvents,
          ),
        );
      },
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
    changes: Listenable.merge([controller, controller.auth]),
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
