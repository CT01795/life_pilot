import 'package:life_pilot/utils/const.dart';

class EventRefreshPolicy {
  const EventRefreshPolicy._();

  static bool canRefresh({
    required String tableName,
    required bool isSignedIn,
    required bool hasCheckedUpdate,
    required bool updatedToday,
    required bool isRunning,
  }) {
    return tableName == TableNames.recommendEvents &&
        isSignedIn &&
        hasCheckedUpdate &&
        !updatedToday &&
        !isRunning;
  }
}
