import 'package:life_pilot/pages/home/model/event/calendar_event.dart';

typedef OfflineHomeSummary = ({
  List<CalendarEvent> events,
  Map<String, dynamic>? accounting,
  Map<String, dynamic>? points,
  String currency,
  num accountingToday,
  int pointsToday,
});
