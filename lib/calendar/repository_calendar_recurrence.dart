import 'package:life_pilot/calendar/model_calendar_recurrence.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

final class RepositoryCalendarRecurrence {
  const RepositoryCalendarRecurrence(this._store, this._client);
  final LocalDataStore _store;
  final SupabaseClient _client;

  Future<EventItem?> advance({
    required EventItem source,
    required DateTime day,
    required String owner,
    required DataStorageLocation storage,
    required bool Function() isCurrent,
  }) async {
    void assertCurrent() {
      if (!isCurrent()) throw StateError('Calendar recurrence scope changed');
    }

    assertCurrent();
    if (storage == DataStorageLocation.local) {
      EventItem? next;
      final saved = await _store.advanceCalendarRecurrence(
        owner: owner,
        id: source.id,
        assertCurrent: assertCurrent,
        buildNext: (row) {
          next = ModelCalendarRecurrence.next(
            EventItem.fromJson(json: row),
            day,
            const Uuid().v4,
          );
          return next == null
              ? null
              : {
                  ...next!.toJson(),
                  Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
                };
        },
      );
      return saved && isCurrent() ? next : null;
    }
    final next = ModelCalendarRecurrence.next(source, day, const Uuid().v4);
    if (next == null) return null;
    final sourceRow = source.toJson();
    final nextRow = next.toJson();
    final saved = await _client.rpc(
      'advance_my_calendar_recurrence',
      params: {
        'p_source_id': source.id,
        'p_expected': {
          'start_date': source.startDate?.toUtc().toIso8601String(),
          'end_date': source.endDate?.toUtc().toIso8601String(),
          'repeat_options': sourceRow['repeat_options'],
        },
        'p_next': {
          for (final key in ['id', 'start_date', 'end_date', 'sub_events'])
            key: nextRow[key],
        },
      },
    );
    if (saved is! bool) {
      throw const FormatException('Invalid recurrence result');
    }
    return saved && isCurrent() ? next : null;
  }
}
