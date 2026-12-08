import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_events_dialog.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';

Future<void> onAddEventPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required DateTime date,
  VoidCallback? onMonthChanged,
  bool closeDay = false,
}) => openEventEditor(
  context,
  isCurrent: controller.captureCalendarMemoryScope(),
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: null,
    initialDate: date,
  ),
  onSaved: (saved) async {
    await controller.addEvent(saved, stayOnCurrentMonth: false);
    if (context.mounted) onMonthChanged?.call();
  },
  closeSource: closeDay ? () => Navigator.pop(context) : null,
);

Future<void> onEditPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
}) => openEventEditor(
  context,
  isCurrent: controller.captureCalendarMemoryScope(),
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: event.copyWith(),
  ),
  onSaved: (saved) => controller.onEditEvent(event: event, updatedEvent: saved),
  closeSource: () => Navigator.pop(context),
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

Future<bool> addCalendarEventToMemory({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
  required AppLocalizations loc,
  required DateTime selectedDate,
  bool Function()? isCurrent,
}) async {
  // 判斷是否已經存在
  final isAlreadyAdded = (await controller.calendarMemoryIds({
    event.id,
  })).contains(event.id);
  if (!context.mounted || isCurrent?.call() == false) return false;

  // 顯示確認對話框
  final shouldTransfer = await confirmCalendarMemorySave(
    eventName: event.name,
    loc: loc,
    isAlreadyAdded: isAlreadyAdded,
  );
  if (!context.mounted || isCurrent?.call() == false) return false;

  if (shouldTransfer) {
    final transferred = await controller.saveCalendarMemory(
      isAlreadyAdded,
      event,
      selectedDate,
    );
    if (transferred != null && context.mounted && isCurrent?.call() != false) {
      AppNavigator.showSnackBar(loc.memoryAddOk);
    }
    return transferred != null;
  } else {
    return isAlreadyAdded;
  }
}

Future<void> editCalendarReminderSettings({
  required BuildContext context,
  required EventItem event,
  required Future<CalendarReminderSaveResult> Function(CalendarReminderSettings)
  save,
  required Future<void> Function() onSaved,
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
  if (result.settingsSaved) await onSaved();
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

Future<List<EventItem>?> loadCalendarDayOrShowRetry({
  required BuildContext context,
  required bool Function() isCurrent,
  required Future<List<EventItem>?> Function() read,
  required VoidCallback onRetry,
}) async {
  try {
    final events = await read();
    return context.mounted && isCurrent() ? events : null;
  } catch (_) {
    if (!context.mounted || !isCurrent()) return null;
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(loc.dashboardLoadFailed),
        action: SnackBarAction(label: loc.retry, onPressed: onRetry),
      ),
    );
    return null;
  }
}

Future<void> openDayDialog(
  BuildContext context,
  ControllerCalendar controller,
  DateTime date, {
  VoidCallback? onMonthChanged,
}) async {
  final loc = AppLocalizations.of(context)!;
  final dateOnly = DateTimeFormatter.dateOnly(date);

  final isCurrent = controller.captureCalendarMemoryScope();
  final visible = DateTimeFormatter.monthOnly(controller.currentMonth);
  bool active() =>
      isCurrent() &&
      DateTimeFormatter.monthOnly(controller.currentMonth) == visible;
  final eventsOfDay = await loadCalendarDayOrShowRetry(
    context: context,
    isCurrent: active,
    read: () => controller.readDayForOpen(dateOnly),
    onRetry: () {
      if (context.mounted && active()) {
        unawaited(
          openDayDialog(
            context,
            controller,
            date,
            onMonthChanged: onMonthChanged,
          ),
        );
      }
    },
  );
  if (!context.mounted || eventsOfDay == null) return;

  /// ✅ ① 如果沒有事件 → 直接跳新增頁
  if (eventsOfDay.isEmpty) {
    await onAddEventPressed(
      context: context,
      controller: controller,
      date: date,
      onMonthChanged: onMonthChanged,
    );

    return; // 🔥 直接結束，不開 Dialog
  }

  /// ✅ ② 有事件 → 才 showDialog
  unawaited(controller.preloadWeatherForDay(eventsOfDay));
  await showDialog<void>(
    context: context,
    builder: (_) => CalendarEventsDialog(
      controllerCalendar: controller,
      date: date,
      loc: loc,
      onMonthChanged: onMonthChanged,
    ),
  );
}
