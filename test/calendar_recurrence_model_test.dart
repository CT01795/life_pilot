import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/repository_calendar_recurrence.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'one stored successor advances nested dates and clears completion',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase('repeat');
      addTearDown(db.close);
      final client = SupabaseClient('https://example.test', 'test');
      addTearDown(client.dispose);
      final store = LocalDataStore.withDatabase(db);
      const owner = 'owner@example.test';
      final day = DateTime(2026, 12, 1);
      final source = EventItem(
        id: 'parent',
        account: owner,
        name: 'Weekly event',
        startDate: day,
        repeatOptions: CalendarRepeatRule.everyWeek,
        isCompleted: true,
        subEvents: [
          EventItem(
            id: 'child',
            name: 'Child',
            isCompleted: true,
            startDate: day.add(const Duration(days: 1)),
            subEvents: [
              EventItem(id: 'nested', name: 'Nested', startDate: day),
            ],
          ),
        ],
      );
      await store.put(
        owner: owner,
        resource: 'calendar_events',
        id: source.id,
        data: source.toJson(),
      );
      final repository = RepositoryCalendarRecurrence(store, client);
      Future<EventItem?> advance() => repository.advance(
        source: source,
        day: day,
        owner: owner,
        storage: DataStorageLocation.local,
        isCurrent: () => true,
      );
      final results = await Future.wait([advance(), advance()]);
      final next = results.whereType<EventItem>().single;
      expect(next.startDate, DateTime(2026, 12, 8));
      expect(next.isCompleted, isFalse);
      expect(next.subEvents.single.startDate, DateTime(2026, 12, 9));
      expect(next.subEvents.single.isCompleted, isFalse);
      expect(next.subEvents.single.id, isNot('child'));
      expect(
        next.subEvents.single.subEvents.single.startDate,
        DateTime(2026, 12, 8),
      );
      final rows = await store.readOnlyRows(
        owner: owner,
        resource: 'calendar_events',
      );
      expect(rows, hasLength(2));
      expect(
        rows.singleWhere((row) => row['id'] == source.id)['repeat_options'],
        'once',
      );
      expect(
        rows.singleWhere((row) => row['id'] == next.id)['repeat_options'],
        'every_week',
      );
    },
  );
}
