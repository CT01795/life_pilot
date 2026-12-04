import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';

void main() {
  test(
    'pending reminder payloads deduplicate IDs and keep old schedules compatible',
    () {
      expect(CalendarReminderPayload.pendingEventIds([]), isEmpty);
      final payload = CalendarReminderPayload.forEvent('event');
      expect(CalendarReminderPayload.pendingEventIds([payload, payload]), {
        'event',
      });
      expect(CalendarReminderPayload.pendingEventIds([payload, null]), isNull);
    },
  );
  test(
    'completed event cancels every reminder instead of scheduling',
    () async {
      final service = _FakeNotificationService();
      final controller = ControllerNotification(service: service);
      final event = EventItem(
        id: 'completed-event',
        isCompleted: true,
        reminderOptions: const [CalendarReminderOption.dayBefore8am],
      );

      await controller.scheduleEventReminders(event: event);

      expect(service.scheduledEvents, isEmpty);
      expect(service.cancelledEventIds, ['completed-event']);
      expect(service.cancelledOptions.single, CalendarReminderOption.values);
    },
  );

  test('active event is still scheduled normally', () async {
    final service = _FakeNotificationService();
    final controller = ControllerNotification(service: service);
    final event = EventItem(id: 'active-event');

    await controller.scheduleEventReminders(event: event);

    expect(service.scheduledEvents, [event]);
    expect(service.cancelledEventIds, isEmpty);
  });

  test(
    'replacement cancels old reminders before scheduling and reports failure',
    () async {
      final service = _FakeNotificationService()..scheduleSucceeds = false;
      final controller = ControllerNotification(service: service);
      final event = EventItem(
        id: 'edited',
        name: 'Edited',
        reminderOptions: [CalendarReminderOption.fifteenMin],
      );
      expect(
        await controller.syncEventReminder(
          event: event,
          previousEventId: 'previous',
        ),
        isFalse,
      );
      expect(service.operations, ['cancel:previous', 'schedule:edited']);
      service.operations.clear();
      service.cancelSucceeds = false;
      expect(
        await controller.syncEventReminder(
          event: event,
          previousEventId: 'previous',
        ),
        isFalse,
      );
      expect(service.operations, ['cancel:previous']);
      service.operations.clear();
      service.cancelSucceeds = true;
      expect(
        await controller.syncEventReminder(
          event: event.copyWith(newReminderOptions: []),
          previousEventId: 'previous',
        ),
        isTrue,
      );
      expect(service.operations, ['cancel:previous']);
    },
  );
}

class _FakeNotificationService implements ServiceNotificationPlatform {
  bool scheduleSucceeds = true;
  bool cancelSucceeds = true;
  final operations = <String>[];
  final List<EventItem> scheduledEvents = [];
  final List<String> cancelledEventIds = [];
  final List<List<CalendarReminderOption>> cancelledOptions = [];

  @override
  FlutterLocalNotificationsPlugin? get plugin => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationResult> scheduleEventReminders({
    required EventItem event,
  }) async {
    scheduledEvents.add(event);
    operations.add('schedule:${event.id}');
    return NotificationResult(success: scheduleSucceeds);
  }

  @override
  Future<NotificationResult> cancelEventReminders({
    required String eventId,
    required List<CalendarReminderOption> reminderOptions,
  }) async {
    cancelledEventIds.add(eventId);
    cancelledOptions.add(List.of(reminderOptions));
    operations.add('cancel:$eventId');
    return NotificationResult(success: cancelSucceeds);
  }

  @override
  Future<List<EventNotification>> getTodayEventNotifications({
    required List<EventItem> events,
    required String close,
  }) async => [];
}
