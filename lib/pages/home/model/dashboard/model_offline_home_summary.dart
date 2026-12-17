import 'package:life_pilot/pages/home/model/event/calendar_event.dart';

typedef OfflineHomeLedgerTarget = ({String id, String? name, String currency});

typedef OfflineHomeSummary = ({
  List<CalendarEvent> events,
  Map<String, dynamic>? accounting,
  Map<String, dynamic>? points,
  String currency,
  num accountingToday,
  int pointsToday,
});
