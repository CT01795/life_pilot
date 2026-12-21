import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:uuid/uuid.dart';

enum EventCopyDestination {
  calendar(TableNames.calendarEvents),
  memory(TableNames.memoryTrace),
  recommendedEvent(TableNames.recommendEvents),
  recommendedAttraction(TableNames.recommendPlaces);

  const EventCopyDestination(this.tableName);

  final String tableName;
}

extension EventCopyDraft on EventItem {
  EventItem copyAsDraft({required String currentAccount}) =>
      EventItem.fromJson(json: toJson())
        ..id = const Uuid().v4()
        ..account = currentAccount
        ..isCompleted = false
        ..isHoliday = false
        ..isTaiwanHoliday = false
        ..isApproved = false
        ..isLike = null
        ..isDislike = null
        ..pageViews = 0
        ..cardClicks = 0
        ..saves = 0
        ..registrationClicks = 0
        ..likeCounts = 0
        ..dislikeCounts = 0
        ..subEvents = subEvents
            .map((item) => item.copyAsDraft(currentAccount: currentAccount))
            .toList(growable: false);
}
