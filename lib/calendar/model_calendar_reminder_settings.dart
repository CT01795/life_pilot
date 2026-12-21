import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/mapper.dart';

typedef CalendarReminderSettings = ({
  CalendarRepeatRule repeat,
  List<CalendarReminderOption> reminders,
});

Map<String, Object?> calendarReminderFields(
  CalendarReminderSettings settings,
) => {
  EventFields.repeatOptions: settings.repeat.key,
  EventFields.reminderOptions: [
    for (final reminder in settings.reminders)
      CalendarReminderMapper.toKey(reminderOption: reminder),
  ],
};

class CalendarReminderSaveResult {
  const CalendarReminderSaveResult({
    required this.settingsSaved,
    this.deviceUpdated = false,
    this.retryDeviceUpdate,
  });

  final bool settingsSaved;
  final bool deviceUpdated;
  final Future<bool?> Function()? retryDeviceUpdate;
}
