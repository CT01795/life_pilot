import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';

class _Platform implements ServiceNotificationPlatform {
  final prepared = <List<String>>[];
  final delivery = Completer<List<EventNotification>>();

  @override
  Future<List<EventNotification>> getTodayEventNotifications({
    required List<EventItem> events,
    required String close,
  }) {
    prepared.add(events.map((event) => event.id).toList());
    return delivery.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'today reminders exclude completed and scheduled rows and coalesce',
    () async {
      final platform = _Platform();
      final notifications = ControllerNotification(service: platform);
      final now = DateTime.now();
      EventItem event(String id, {bool completed = false}) => EventItem(
        id: id,
        name: id,
        startDate: now.subtract(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1)),
        isCompleted: completed,
      );
      final events = [
        event('completed', completed: true),
        event('scheduled'),
        event('eligible'),
      ];
      Future<void> open() => notifications.presentTodayEvents(
        account: 'a@example.com',
        events: events,
        closeText: 'Close',
        isCurrent: () => true,
        pending: {'scheduled'},
      );
      final first = open();
      await open();
      expect(platform.prepared, [
        ['eligible'],
      ]);
      platform.delivery.complete([]);
      await first;
    },
  );
}
