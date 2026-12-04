import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_events_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';

Future<void> onAddEventPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required DateTime date,
}) => openCalendarEditor(
  context,
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: null,
    initialDate: date,
  ),
  onSaved: (saved) =>
      controller.handleCrossMonthTap(tappedDate: saved.startDate!),
  closeDay: () => Navigator.pop(context, true),
);

Future<void> onEditPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
}) => openCalendarEditor(
  context,
  builder: (_) => PageCalendarAdd(
    controllerCalendar: controller,
    existingEvent: event.copyWith(),
  ),
  onSaved: (saved) => controller.onEditEvent(event: event, updatedEvent: saved),
  closeDay: () => Navigator.pop(context),
);

Future<void> onDeletePressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
  required AppLocalizations loc,
}) async {
  final shouldDelete = await showConfirmationDialog(
    content: '${loc.eventDelete}「${event.name}」？',
    confirmText: loc.delete,
    cancelText: loc.cancel,
  );

  if (shouldDelete != true || !context.mounted) return;

  try {
    await controller.deleteEvent(event);
    if (!context.mounted) return;
    AppNavigator.showSnackBar(loc.deleteOk);
  } catch (error, stackTrace) {
    logger.e(
      'Delete calendar event failed',
      error: error,
      stackTrace: stackTrace,
    );
    if (!context.mounted) return;
    AppNavigator.showErrorBar(loc.deleteError);
    return;
  }

  if (Navigator.of(context).canPop()) {
    Navigator.of(context).pop(true);
  }
}

Future<bool> onMemoryCheckboxChanged({
  required BuildContext context,
  required ControllerCalendar controller,
  required bool? value,
  required EventItem event,
  required AppLocalizations loc,
  required DateTime selectedDate,
  bool Function()? isCurrent,
}) async {
  final tmpValue = value ?? false;

  // 取消選擇直接 toggle
  if (!tmpValue) {
    controller.toggleEventSelection(event.id, false);
    return false;
  }

  // 判斷是否已經存在
  final isAlreadyAdded = await controller.handleEventCheckboxIsAlreadyAdd(
    event,
    tmpValue,
  );
  if (!context.mounted || isCurrent?.call() == false) return false;

  // 顯示確認對話框
  final shouldTransfer = await confirmCalenderEventTransfer(
    context: context,
    event: event,
    controller: controller,
    loc: loc,
    isAlreadyAdded: isAlreadyAdded,
  );
  if (!context.mounted || isCurrent?.call() == false) return false;

  if (shouldTransfer ?? false) {
    final transferred = await controller.handleEventCheckboxTransfer(
      tmpValue,
      isAlreadyAdded,
      event,
      selectedDate,
    );
    if (transferred != null && context.mounted && isCurrent?.call() != false) {
      AppNavigator.showSnackBar(loc.memoryAddOk);
    }
    return transferred != null;
  } else {
    controller.toggleEventSelection(event.id, false);
    return isAlreadyAdded;
  }
}

Future<void> onAlarmPressed({
  required BuildContext context,
  required ControllerCalendar controller,
  required EventItem event,
}) => editCalendarReminderSettings(
  context: context,
  event: event,
  save: (settings) =>
      controller.saveReminderSettings(event: event, settings: settings),
  onSaved: () async => Navigator.pop(context),
);

Future<void> editCalendarReminderSettings({
  required BuildContext context,
  required EventItem event,
  required Future<CalendarReminderSaveResult> Function(CalendarReminderSettings)
  save,
  required Future<void> Function() onSaved,
}) async {
  final loc = AppLocalizations.of(context)!;
  final settings = await _showAlarmSettingsDialog(context, event, loc);
  bool isCurrent() =>
      context.mounted && ModalRoute.of(context)?.isCurrent == true;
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
) async {
  final repeatOptions = CalendarRepeatRule.values;
  final reminderOptions = CalendarReminderOption.values;

  CalendarRepeatRule selectedRepeat = event.repeatOptions;
  Set<CalendarReminderOption> selectedReminders = {...event.reminderOptions};

  final result = await showDialog<CalendarReminderSettings>(
    context: context,
    barrierDismissible: true,
    builder: (_) {
      return AlertDialog(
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
    },
  );
  return result;
}

Future<void> openDayDialog(
  BuildContext context,
  ControllerCalendar controller,
  DateTime date,
) async {
  final loc = AppLocalizations.of(context)!;
  final dateOnly = DateTimeFormatter.dateOnly(date);

  // ✅ 若點到的是不同月份，就先載入那個月份的資料
  await controller.handleCrossMonthTap(tappedDate: date);
  final eventsOfDay = controller.getEventsOfDay(dateOnly);

  /// ✅ ① 如果沒有事件 → 直接跳新增頁
  if (eventsOfDay.isEmpty) {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PageCalendarAdd(
          controllerCalendar: controller,
          existingEvent: null,
          initialDate: date,
        ),
      ),
    );

    if (result != null && result.startDate != null && result is EventItem) {
      await controller.loadCalendarEvents(month: controller.currentMonth);
    }

    return; // 🔥 直接結束，不開 Dialog
  }

  /// ✅ ② 有事件 → 才 showDialog
  unawaited(controller.preloadWeatherForDay(eventsOfDay));
  final shouldReload = await showDialog<bool>(
    context: context,
    builder: (_) => CalendarEventsDialog(
      controllerCalendar: controller,
      date: date,
      loc: loc,
    ),
  );

  if (shouldReload == true) {
    await controller.loadCalendarEvents(month: controller.currentMonth);
  }
}
