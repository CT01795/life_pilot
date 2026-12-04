import 'package:life_pilot/utils/enum.dart';

typedef CalendarReminderSettings = ({
  CalendarRepeatRule repeat,
  List<CalendarReminderOption> reminders,
});

class CalendarReminderSaveResult {
  const CalendarReminderSaveResult({
    required this.settingsSaved,
    this.deviceUpdated = false,
  });

  final bool settingsSaved;
  final bool deviceUpdated;
}
