import 'package:flutter/foundation.dart';
import 'package:life_pilot/utils/service/platforms/notification_mobile.dart';
import 'package:life_pilot/utils/service/platforms/notification_web.dart';
import 'service_notification_platform.dart';

ServiceNotificationPlatform? _instance;

// 取得目前使用的通知服務
ServiceNotificationPlatform getNotificationService() {
  // 若已存在實例，直接回傳
  if (_instance != null) return _instance!;

  // 根據平台建立對應實作
  if (kIsWeb) {
    _instance = NotificationServiceWeb();
  } else {
    _instance = NotificationServiceMobile();
  }
  return _instance!;
}
