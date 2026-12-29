import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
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

List<EventCopyDestination> localEventCopyDestinations(
  bool Function(String) allowsResource,
) => [
  for (final destination in const [
    EventCopyDestination.calendar,
    EventCopyDestination.memory,
  ])
    if (allowsResource(destination.tableName)) destination,
];

/// Tracks only reads that have not yet finished successfully after a save.
final class EventCopyRefresh {
  EventCopyRefresh(this._isCurrent, Iterable<Future<void> Function()> reads)
    : _pending = List.of(reads);
  final bool Function() _isCurrent;
  final List<Future<void> Function()> _pending;
  bool _running = false;
  bool get canRetry => !_running && _isCurrent() && _pending.isNotEmpty;

  Future<void> run() async {
    if (_running) return;
    _running = true;
    try {
      for (final read in List.of(_pending)) {
        if (!_isCurrent()) return;
        try {
          await read();
          _pending.remove(read);
        } catch (_) {
          // The write already finished; only this read remains pending.
        }
      }
    } finally {
      _running = false;
    }
  }
}

extension EventCopyDraft on EventItem {
  /// The review applies to the published item, not a new personal copy.
  /// Carry across only an already checked inline cover, never a remote image.
  EventItem recommendationCopySource() {
    final copy = EventItem.fromJson(json: toJson());
    copy.masterGraphUrl = reviewedCover
        ? recommendationInlineCover(masterGraphUrl)
        : null;
    for (final child in copy.subEvents) {
      child.masterGraphUrl = null;
    }
    return copy;
  }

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
