import 'package:flutter/material.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/recommended_event.dart';
import 'package:life_pilot/pages/home/model/place/recommended_place.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:uuid/uuid.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/text_normalization.dart';

class CalendarService {
  Future<bool> _storesLocally(String account) async =>
      await LocalDataStore.instance.preferredLocation(account) ==
      DataStorageLocation.local;

  Future<CalendarEvent?> addRecommendedEventToCal({
    required String account,
    required RecommendedEvent event,
    DateTime? scheduledDate,
    TimeOfDay? scheduledTime,
    bool allowDuplicate = false,
  }) async {
    final today = DateTimeFormatter.dateOnly(DateTime.now());
    final sourceDate = DateTimeFormatter.dateOnly(event.startDate ?? today);
    final defaultDate = sourceDate.isBefore(today) ? today : sourceDate;
    final startDate = DateTimeFormatter.dateOnly(scheduledDate ?? defaultDate);
    return _addRecommendation(
      account,
      'event',
      startDate,
      allowDuplicate,
      {
        Fields.id: event.id,
        'master_url': event.masterUrl,
        'start_date': startDate.toUtc().toIso8601String(),
        'start_time': (scheduledTime ?? event.startTime)?.formatTimeString(),
        'end_time': event.endTime?.formatTimeString(),
        EventFields.country: event.country,
        'city': event.city,
        'location': event.location,
        'name': event.name,
        'type': event.type,
        'description': event.description,
      },
      () => LocalDataStore.instance.contains(
        owner: account,
        resource: TableNames.calendarEvents,
        id: event.id,
      ),
    );
  }

  Future<CalendarEvent?> addRecommendedPlaceToCal({
    required String account,
    required RecommendedPlace place,
    DateTime? scheduledDate,
    TimeOfDay? scheduledTime,
    bool allowDuplicate = false,
  }) async {
    final now = DateTime.now();
    final date = DateTimeFormatter.dateOnly(scheduledDate ?? now);
    return _addRecommendation(
      account,
      'place',
      date,
      allowDuplicate,
      {
        Fields.id: const Uuid().v4(),
        'master_url': place.masterUrl,
        'start_date': date.toUtc().toIso8601String(),
        'start_time': (scheduledTime ?? TimeOfDay.fromDateTime(now))
            .formatTimeString(),
        EventFields.country: place.country,
        'city': place.city,
        'location': place.location,
        'name': place.name,
        'type': place.type,
        'description': place.description,
      },
      () async =>
          await LocalDataStore.instance.readOnlyFirstMatchingRow(
            owner: account,
            resource: TableNames.calendarEvents,
            matches: (row) {
              final start = tryParseDateTimeValue(
                parseStringValue(row['start_date']),
                toLocal: true,
              );
              return normalizedTextEquals(row['name'], place.name) &&
                  normalizedTextEquals(
                    row[EventFields.country],
                    place.country,
                  ) &&
                  normalizedTextEquals(row['city'], place.city) &&
                  normalizedTextEquals(row['location'], place.location) &&
                  start != null &&
                  DateUtils.isSameDay(start, date);
            },
          ) !=
          null,
    );
  }

  Future<CalendarEvent?> _addRecommendation(
    String account,
    String kind,
    DateTime day,
    bool allowDuplicate,
    Map<String, Object?> data,
    Future<bool> Function() duplicateLocally,
  ) async {
    data.addAll({
      Fields.account: account,
      'end_date': null,
      'is_completed': false,
    });
    if (await _storesLocally(account)) {
      final duplicate = await duplicateLocally();
      if (duplicate && !allowDuplicate) return null;
      if (duplicate) data[Fields.id] = const Uuid().v4();
      await LocalDataStore.instance.put(
        owner: account,
        resource: TableNames.calendarEvents,
        id: parseStringValue(data[Fields.id]),
        data: data,
      );
      return CalendarEvent.fromJson(data);
    }

    final current = supabase.auth.currentUser?.email;
    if (current == null || !normalizedTextEquals(current, account)) {
      throw StateError('Calendar account changed');
    }
    final nextDay = DateTime(day.year, day.month, day.day + 1);
    final result = await supabase.rpc(
      'add_my_recommendation_to_calendar',
      params: {
        'p_kind': kind,
        'p_event': data,
        'p_day_start': day.toUtc().toIso8601String(),
        'p_day_end': nextDay.toUtc().toIso8601String(),
        'p_allow_duplicate': allowDuplicate,
      },
    );
    if (!normalizedTextEquals(supabase.auth.currentUser?.email, account)) {
      throw StateError('Calendar account changed');
    }
    if (result is Map && result['duplicate'] == true) return null;
    final id = result is Map ? result['id'] : null;
    if (id is! String || id.isEmpty)
      throw const FormatException('Invalid calendar copy response');
    return CalendarEvent.fromJson({...data, Fields.id: id});
  }

  /// 加入回憶
  Future<void> addCalendarEventToMemory({
    required String account,
    required CalendarEvent event,
    required String? id,
    DateTime? selectedDate,
  }) async {
    final memoryDate = selectedDate ?? DateTime.now();
    final data = <String, Object?>{
      // 新的 id
      Fields.id: id ?? const Uuid().v4(),
      Fields.account: account,
      'master_url': event.masterUrl,
      'start_date': event.startDate?.toUtc().toIso8601String(),
      'end_date': event.endDate?.toUtc().toIso8601String(),
      'start_time': event.startTime?.formatTimeString(),
      'end_time': event.endTime?.formatTimeString(),
      EventFields.country: event.country,
      'city': event.city,
      'location': event.location,
      'name': event.name,
      'type': event.type,
      'description': event.description,
      EventFields.subEvents: event.subEventsForDate(memoryDate),
      'is_completed': false,
    };
    if (await _storesLocally(account)) {
      await LocalDataStore.instance.put(
        owner: account,
        resource: TableNames.memoryTrace,
        id: parseStringValue(data[Fields.id]),
        data: data,
      );
      return;
    }
    await supabase.from(TableNames.memoryTrace).insert(data);
  }
}
