import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:life_pilot/apps/config_app.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/calendar/service_reminder.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart'
    show DateTimeCompare, DateTimeFormatter;
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationServiceMobile implements ServiceNotificationPlatform {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _canScheduleExactNotifications = false;

  @override
  FlutterLocalNotificationsPlugin? get plugin => _plugin;

  @override
  Future<void> initialize() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(CalendarConfig.tzLocation));

    const android = AndroidInitializationSettings(CalendarMisc.androidIcon);
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: InitializationSettings(android: android, iOS: ios, macOS: ios),
    );
    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    if (Platform.isAndroid) {
      // ✅ Android 13+ 通知權限請求
      if (!await Permission.notification.isGranted) {
        await Permission.notification.request();
      }
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      _canScheduleExactNotifications =
          await android?.canScheduleExactNotifications() ?? false;
      if (!_canScheduleExactNotifications) {
        _canScheduleExactNotifications =
            await android?.requestExactAlarmsPermission() ?? false;
      }
    }

    if (Platform.isIOS) {
      // ✅ iOS 通知權限請求
      // 無法使用 _plugin，只能呼叫原生層或透過外部 plugin 處理
      final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
      final ios = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  // ------------------ 排程事件提醒 ------------------
  @override
  Future<NotificationResult> scheduleEventReminders({
    required EventItem event,
  }) async {
    try {
      if (event.startDate == null || event.startTime == null) {
        return NotificationResult(success: false, message: '');
      }

      DateTime targetDT = DateTimeFormatter.getDateTime(
        event.startDate,
        event.startTime,
      );
      final now = DateTime.now().subtract(Duration(hours: 1));
      var scheduled = 0;
      for (final option in event.reminderOptions) {
        final reminderTime = ServiceReminder.getReminderTime(
          reminderOption: option,
          event: event,
          targetTime: targetDT,
        );

        if (reminderTime.isBefore(now)) {
          // 避免過去的通知
          continue;
        }

        final id = ServiceReminder.generateNotificationId(
          eventId: event.id,
          reminderOption: option,
        );
        final title =
            '**: ${event.startDate!.formatDateString(passYear: true, formatShow: true)} ${event.startTime?.formatTimeString()} ${event.name}';
        final details = _buildNotificationDetails();
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: '',
          payload: CalendarReminderPayload.forEvent(event.id),
          scheduledDate: tz.TZDateTime.from(reminderTime, tz.local),
          notificationDetails: details,
          androidScheduleMode: _canScheduleExactNotifications
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
        scheduled++;
      }
      return NotificationResult(success: scheduled > 0);
    } catch (e) {
      return NotificationResult(success: false, message: e.toString());
    }
  }

  // ------------------ 即時通知 ------------------
  Future<EventNotification> _showImmediateNotification({
    required EventItem event,
    required DateTime now,
  }) async {
    // 通知ID，建議用事件ID或其它唯一數字
    final int notificationId = ServiceReminder.generateNotificationId(
      eventId: event.id,
      reminderOption: CalendarReminderOption.fifteenMin,
    );
    // 通知標題
    final String title =
        '${!DateTimeCompare.isSameDayFutureTime(event.startDate, event.startTime, now) ? (!((event.endDate != null && DateTimeCompare.isSameDayFutureTime(event.endDate, event.endTime, now)) || (event.endDate == null && event.endTime != null && DateTimeCompare.isSameDayFutureTime(event.startDate, event.endTime, now))) ? now.formatDateString(passYear: true, formatShow: true) : '${event.endDate == null ? event.startDate!.formatDateString(passYear: true, formatShow: true) : event.endDate!.formatDateString(passYear: true, formatShow: true)} ${event.startTime!.formatTimeString()}') : '${event.startDate!.formatDateString(passYear: true, formatShow: true)} ${event.startTime!.formatTimeString()}'} ${event.name}';

    return EventNotification(
      id: notificationId,
      title: title,
      body: '',
      details: _buildNotificationDetails(),
      payload: event.id.toString(),
    );
  }

  // ------------------ 取消事件提醒 ------------------
  @override
  Future<NotificationResult> cancelEventReminders({
    required String eventId,
    required List<CalendarReminderOption> reminderOptions,
  }) async {
    try {
      for (final option in reminderOptions) {
        await _plugin.cancel(
          id: ServiceReminder.generateNotificationId(
            eventId: eventId,
            reminderOption: option,
          ),
        );
      }
      return NotificationResult(success: true);
    } catch (e) {
      return NotificationResult(success: false, message: e.toString());
    }
  }

  // ------------------ 今日事件通知 ------------------
  @override
  Future<List<EventNotification>> getTodayEventNotifications({
    required List<EventItem> events,
    required String close,
  }) async {
    if (events.isEmpty) return [];

    final now = DateTime.now().subtract(const Duration(hours: 1));

    //改用 Future.wait() 平行執行多個通知生成。
    return Future.wait(
      events.map((event) => _showImmediateNotification(event: event, now: now)),
    );
  }

  // ------------------ 共用通知設定 ------------------
  NotificationDetails _buildNotificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      'event_channel',
      'Event Notifications',
      channelDescription: 'Reminders and upcoming events',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return const NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
    );
  }
}
