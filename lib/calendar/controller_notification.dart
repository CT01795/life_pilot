import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/service/platforms/notification_util.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';
import 'package:life_pilot/utils/service/service_notification/notification_overlay.dart';

class ControllerNotification {
  final ServiceNotificationPlatform _service;
  (int, int, int)? _today;
  final _presentingToday = <(String, String)>{};
  final _presentedToday = <(String, String)>{};
  ServiceNotificationPlatform get service => _service;

  ControllerNotification({required this._service});

  static Future<EventDeletionResult> afterReminderCancellation(
    Future<bool> Function() cancel,
  ) async {
    Future<bool> attempt() async {
      try {
        return await cancel();
      } catch (error, stackTrace) {
        logger.w(
          'Deleted event reminder could not be cancelled',
          error: error,
          stackTrace: stackTrace,
        );
        return false;
      }
    }

    return EventDeletionResult(retryReminder: await attempt() ? null : attempt);
  }

  Future<void> initialize() async {
    await _service.initialize();
  }

  Future<Set<String>?> pendingReminderEventIds() async {
    try {
      final requests = await _service.plugin?.pendingNotificationRequests();
      if (requests == null) return null;
      return CalendarReminderPayload.pendingEventIds(
        requests.map((request) => request.payload),
      );
    } catch (_) {
      // Older platform implementations may not support listing requests.
      return null;
    }
  }

  Future<NotificationResult> scheduleEventReminders({
    required EventItem event,
  }) async {
    if (event.isCompleted) {
      return cancelAllEventReminders(eventId: event.id);
    }
    return _service.scheduleEventReminders(event: event);
  }

  Future<NotificationResult> cancelAllEventReminders({
    required String eventId,
  }) => _service.cancelEventReminders(
    eventId: eventId,
    reminderOptions: CalendarReminderOption.values,
  );

  /// Notification errors never turn a committed event write into a save error.
  Future<bool> syncEventReminder({
    required EventItem event,
    String? previousEventId,
    bool initializeFirst = false,
    bool cancelOnly = false,
  }) async {
    try {
      if (initializeFirst) await initialize();
      final onlyCancel =
          cancelOnly || event.isCompleted || event.reminderOptions.isEmpty;
      final idToCancel = previousEventId ?? (onlyCancel ? event.id : null);
      if (idToCancel != null) {
        final cancellation = await cancelAllEventReminders(eventId: idToCancel);
        if (!cancellation.success) return false;
      }
      if (onlyCancel) return true;
      return (await scheduleEventReminders(event: event)).success;
    } catch (error, stackTrace) {
      logger.w(
        'Device reminder update failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}

extension CalendarTodayNotifications on ControllerNotification {
  Future<void> presentTodayEvents({
    required String account,
    required List<EventItem> events,
    required String closeText,
    required bool Function() isCurrent,
    Set<String> pending = const {},
  }) async {
    if (!isCurrent()) return;
    final now = DateTime.now();
    final date = (now.year, now.month, now.day);
    if (_today != date) {
      _today = date;
      _presentedToday.clear();
    }
    final chosen = [
      for (final event in getTodayEventNotificationsList(events: events))
        if (!pending.contains(event.id) &&
            !_presentedToday.contains((account, event.id)) &&
            _presentingToday.add((account, event.id)))
          event,
    ];
    if (chosen.isEmpty) return;
    try {
      final notices = await _service.getTodayEventNotifications(
        events: chosen,
        close: closeText,
      );
      if (notices.isEmpty || !isCurrent()) return;
      if (kIsWeb) {
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!isCurrent()) return;
        final notice = notices.first;
        showWebOverlay(
          title: notice.title,
          body: notice.body,
          tooltip: notice.message ?? '',
        );
      } else {
        final plugin = service.plugin;
        if (plugin == null) return;
        for (final notice in notices) {
          if (!isCurrent()) break;
          final id = notice.id;
          if (id == null) continue;
          await plugin.show(
            id: id,
            title: notice.title,
            body: notice.body,
            notificationDetails: notice.details,
            payload: notice.payload,
          );
          if (notice.payload case final String eventId) {
            if (_today == date) _presentedToday.add((account, eventId));
          }
        }
        return;
      }
      if (_today == date) {
        _presentedToday.addAll(chosen.map((event) => (account, event.id)));
      }
    } catch (error, stackTrace) {
      logger.w(
        'Could not present today’s calendar reminders',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _presentingToday.removeAll(chosen.map((event) => (account, event.id)));
    }
  }
}
