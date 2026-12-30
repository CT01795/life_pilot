import 'package:life_pilot/event/model_event_item.dart';

enum LinkedLedgerSourceKind { schedule, memory }

/// Keeps the event association independent of the editable record description.
class ModelLinkedEntryDraft {
  const ModelLinkedEntryDraft({
    required this.id,
    required this.name,
    required this.kind,
    this.date,
  });

  factory ModelLinkedEntryDraft.fromEvent(
    EventBase event,
    LinkedLedgerSourceKind kind, {
    String? id,
  }) => ModelLinkedEntryDraft(
    id: id ?? event.id,
    name: event.name,
    kind: kind,
    date: event.startDate,
  );

  final String id;
  final String name;
  final LinkedLedgerSourceKind kind;
  final DateTime? date;
}
