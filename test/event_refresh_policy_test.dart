import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/event_refresh_policy.dart';
import 'package:life_pilot/utils/const.dart';

void main() {
  bool canRefresh({
    String tableName = TableNames.recommendEvents,
    bool isSignedIn = true,
    bool hasCheckedUpdate = true,
    bool updatedToday = false,
    bool isRunning = false,
  }) => EventRefreshPolicy.canRefresh(
    tableName: tableName,
    isSignedIn: isSignedIn,
    hasCheckedUpdate: hasCheckedUpdate,
    updatedToday: updatedToday,
    isRunning: isRunning,
  );

  test('signed-in user can refresh recommendations after the status check', () {
    expect(canRefresh(), isTrue);
  });

  test('cannot refresh when already updated today', () {
    expect(canRefresh(updatedToday: true), isFalse);
  });

  test('cannot refresh while another update runs', () {
    expect(canRefresh(isRunning: true), isFalse);
  });

  test('button stays hidden before update status check finishes', () {
    expect(canRefresh(hasCheckedUpdate: false), isFalse);
  });

  test('signed-out and guest users cannot trigger refresh', () {
    expect(canRefresh(isSignedIn: false), isFalse);
  });

  test('refresh is never available for a non-recommended-event table', () {
    expect(canRefresh(tableName: TableNames.calendarEvents), isFalse);
  });
}
