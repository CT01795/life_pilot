import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_events_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_read_feedback.dart';
import 'package:life_pilot/calendar/widgets_calendar_editor_flow.dart';
import 'package:life_pilot/calendar/widgets_calendar_reminder_dialog.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/date_time.dart';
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
  bool fromDayDialog = false,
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
  fromDayDialog: fromDayDialog,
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
  final settings = await showCalendarReminderDialog(
    context,
    event: event,
    scope: scope,
  );
  bool isCurrent() =>
      context.mounted &&
      scope.isCurrent() &&
      ModalRoute.of(context)?.isCurrent == true;
  if (settings == null || !isCurrent()) return;
  final result = await save(settings);
  if (!context.mounted || !isCurrent()) return;
  final loc = AppLocalizations.of(context)!;
  final selected = settings.reminders.isEmpty
      ? loc.alarmNoReminder
      : settings.reminders.map((r) => r.label(loc)).join(', ');
  final success = '${loc.editorSaved} · $selected';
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
        action: result.settingsSaved && !updated && retry != null
            ? SnackBarAction(
                label: loc.alarmRetryDeviceUpdate,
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

Future<void> runCalendarDayOpen({
  required BuildContext context,
  required DateTime date,
  required bool Function() Function() begin,
  required Listenable changes,
  required Future<List<EventItem>?> Function() read,
  required Future<void> Function(List<EventItem>) onOpened,
}) async {
  if (!context.mounted) return;
  final sourceIsCurrent = CalendarDayReadFeedback.captureSource(context);
  if (!sourceIsCurrent()) return;
  final request = begin();
  bool isCurrent() => sourceIsCurrent() && request();
  if (!isCurrent()) return;
  final feedback = CalendarDayReadFeedback.track(
    context,
    date: date,
    scope: (changes: changes, isCurrent: isCurrent),
  );
  Future<void> readAndOpen() async {
    if (!isCurrent()) return feedback.finish();
    List<EventItem>? events;
    try {
      events = await read();
    } catch (_) {
      if (isCurrent()) {
        feedback.fail(readAndOpen);
      } else {
        feedback.finish();
      }
      return;
    }
    feedback.finish();
    if (isCurrent() && events != null) await onOpened(events);
  }

  await readAndOpen();
}

Future<void> openDayDialog(
  BuildContext context,
  ControllerCalendar controller,
  DateTime date, {
  VoidCallback? onMonthChanged,
}) async {
  final dateOnly = DateTimeFormatter.dateOnly(date);
  Future<void> showDay() => showDialog<void>(
    context: context,
    builder: (_) => CalendarEventsDialog(
      controllerCalendar: controller,
      date: dateOnly,
      onMonthChanged: onMonthChanged,
    ),
  );

  await runCalendarDayOpen(
    context: context,
    date: dateOnly,
    begin: controller.beginDayOpen,
    changes: Listenable.merge([controller, controller.auth]),
    read: () => controller.readDayForOpen(dateOnly),
    onOpened: (events) async {
      if (events.isNotEmpty) unawaited(controller.preloadWeatherForDay(events));
      await showDay();
    },
  );
}
