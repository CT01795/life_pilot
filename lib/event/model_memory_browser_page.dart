import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/value_parser.dart';

typedef MemoryBrowserPage = ({
  List<EventItem> events,
  Map<String, int> cities,
  int total,
  bool hasMore,
});

MemoryBrowserPage decodeMemoryBrowserPage(
  Map json,
  EventItem Function(Map<String, dynamic>) decodeEvent,
) => (
  events: List.unmodifiable([
    for (final row in json['events'] as List)
      decodeEvent(Map<String, dynamic>.from(row as Map)),
  ]),
  cities: Map.unmodifiable({
    for (final entry in (json['city_counts'] as Map).entries)
      entry.key as String: parseIntValue(entry.value),
  }),
  total: parseIntValue(json['total']),
  hasMore: json['has_more'] == true,
);
