import 'package:life_pilot/event/model_event_date_range.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_regions.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/event/model_event_search_query.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/json_object_list_parser.dart';

typedef OfflineMemoryPage = ({
  List<Map<String, dynamic>> rows,
  Map<String, int> cityCounts,
  int total,
});

/// Reuses the event matching rules without retaining full memory records.
class ModelOfflineMemorySearch {
  ModelOfflineMemorySearch({
    required String keywords,
    required this.labels,
    DateTime? start,
    DateTime? end,
  }) : _keywords = ModelEventSearchQuery(keywords),
       _dates = ModelEventDateRange(start: start, end: end);

  final EventSearchLabels labels;
  final ModelEventSearchQuery _keywords;
  final ModelEventDateRange _dates;
  final _text = ModelEventSearchIndex();

  bool matchesDates(Map row) =>
      (_dates.start == null && _dates.end == null) ||
      _dates.matches(EventItem.fromJson(json: Map<String, dynamic>.from(row)));

  bool get hasKeywords => !_keywords.isEmpty;

  static String cityOf(Map row) =>
      eventRegionKey(row[EventFields.city]?.toString() ?? '');

  bool matchesKeywords(Map row) {
    final event = EventItem.fromJson(json: Map<String, dynamic>.from(row));
    return _matchesEventKeywords(event);
  }

  bool matchesSavedMemory(EventItem event, {required Set<String> cities}) =>
      (cities.isEmpty || cities.contains(eventRegionKey(event.city))) &&
      _dates.matches(event) &&
      _matchesEventKeywords(event);

  bool _matchesEventKeywords(EventItem event) {
    try {
      return _keywords.matchesWithText(
        event,
        containsText: (word) => _text.contains(event, word, labels: labels),
      );
    } finally {
      _text.clear();
    }
  }

  static Map<String, Object?> projection(Map row) => {
    ..._fields(row),
    EventFields.subEvents: [
      for (final child in parseJsonObjectList(row[EventFields.subEvents]))
        _fields(child),
    ],
  };

  static Map<String, Object?> _fields(Map row) => {
    for (final field in const [
      Fields.id,
      EventFields.name,
      EventFields.city,
      EventFields.location,
      EventFields.type,
      EventFields.description,
      EventFields.unit,
      EventFields.isFree,
      EventFields.isOutdoor,
      EventFields.ageMin,
      EventFields.ageMax,
      EventFields.priceMin,
      EventFields.priceMax,
    ])
      if (row[field] is String || row[field] is bool || row[field] is num)
        field: row[field],
  };
}
