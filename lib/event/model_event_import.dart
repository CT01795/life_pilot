import 'package:life_pilot/event/model_event_item.dart';

/// Groups imported rows before any write. An orphan child is an invalid file.
List<EventItem> groupImportedEvents(Iterable<EventItem> rows) {
  final parents = <EventItem>[];
  const prefix = '  └';
  for (final row in rows) {
    if (!row.name.startsWith(prefix)) {
      parents.add(row.copyWith());
      continue;
    }
    if (parents.isEmpty) throw const FormatException('Missing parent event');
    parents.last.subEvents.add(
      row.copyWith(newName: row.name.substring(prefix.length).trimLeft()),
    );
  }
  return parents;
}
