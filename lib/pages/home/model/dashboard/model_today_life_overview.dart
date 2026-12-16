import 'package:life_pilot/pages/home/model/event/calendar_event.dart';

typedef TodayLedgerOverview = ({
  bool hasAccount,
  bool ready,
  bool loading,
  num? total,
});

typedef TodayLifeOverview = ({
  List<CalendarEvent> events,
  bool scheduleReady,
  bool scheduleLoading,
  TodayLedgerOverview accounting,
  TodayLedgerOverview points,
  String currency,
});
