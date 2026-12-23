import 'dart:async';
import 'dart:ui';

import 'package:life_pilot/calendar/model_calendar_holidays.dart';
import 'package:life_pilot/calendar/repository_calendar_holiday_refresh.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/repository_external_cache.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:uuid/uuid.dart';

import '../utils/logger.dart';

class ServiceCalendar {
  static final Uuid _uuid = const Uuid();
  static const Set<String> _supportedLanguages = {'zh', 'en', 'ja', 'ko'};
  static final Map<String, Future<List<CalendarHolidayRecord>>> _yearCache = {};
  static DateTime? _cacheUtcDate;

  static String _language(Locale locale) =>
      _supportedLanguages.contains(locale.languageCode.toLowerCase())
      ? locale.languageCode.toLowerCase()
      : 'zh';

  static Future<CalendarHolidaySnapshot> readDeviceHolidays(
    LocalDataStore store,
    DateTime start,
    DateTime end,
    Locale locale,
  ) async {
    final years = ModelCalendarHolidays.requiredYears(start, end);
    final rows = await Future.wait(
      years.map((year) async {
        try {
          return await store.readDeviceHolidayYear(_language(locale), year);
        } catch (error) {
          logger.w('Could not read device holiday year', error: error);
          return null;
        }
      }),
    );
    return (
      available: rows.every((row) => row != null),
      events: ModelCalendarHolidays.project(
        records: ModelCalendarHolidays.parseRows([
          for (final row in rows) ...?row,
        ]),
        start: start,
        end: end,
        createId: () => 'holiday_${_uuid.v4()}',
      ),
    );
  }

  static Future<void> _saveDeviceHolidays(
    String language,
    Map<int, List<CalendarHolidayRecord>> rows,
  ) async {
    try {
      await Future.wait([
        for (final entry in rows.entries)
          LocalDataStore.instance.writeDeviceHolidayYear(language, entry.key, [
            for (final record in entry.value)
              {
                'date': record.date.toIso8601String(),
                'summary': record.summary,
              },
          ]),
      ]);
    } catch (error) {
      logger.w('Could not save holidays on device', error: error);
    }
  }

  static Future<CalendarHolidaySnapshot> fetchHolidays(
    DateTime start,
    DateTime end,
    Locale locale, {
    bool force = false,
  }) async {
    final accessToken = supabase.auth.currentSession?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      logger.w('Skip holidays because the user session is unavailable');
      return (available: false, events: const <EventItem>[]);
    }

    final languageCode = _language(locale);

    try {
      _clearCacheAfterUtcDateChange();

      final startDate = DateTime(start.year, start.month, start.day);
      final endDate = DateTime(end.year, end.month, end.day);
      if (!endDate.isAfter(startDate)) {
        return (available: true, events: const <EventItem>[]);
      }

      final records = await _getHolidayYears(
        start: startDate,
        end: endDate,
        languageCode: languageCode,
        accessToken: accessToken,
        force: force,
      );
      return (
        available: true,
        events: ModelCalendarHolidays.project(
          records: records,
          start: startDate,
          end: endDate,
          createId: () => 'holiday_${_uuid.v4()}',
        ),
      );
    } catch (e, stack) {
      logger.e('Fetch holidays failed', error: e, stackTrace: stack);
      return (available: false, events: const <EventItem>[]);
    }
  }

  static void _clearCacheAfterUtcDateChange() {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    if (_cacheUtcDate != today) {
      _yearCache.clear();
      _cacheUtcDate = today;
    }
  }

  static Future<List<CalendarHolidayRecord>> _getHolidayYears({
    required DateTime start,
    required DateTime end,
    required String languageCode,
    required String accessToken,
    required bool force,
  }) async {
    final years = ModelCalendarHolidays.requiredYears(start, end);
    if (force) {
      final date = _cacheUtcDate;
      final before = {
        for (final year in years) year: _yearCache['$languageCode:$year'],
      };
      final work = _refreshHolidayYears(
        years: years,
        languageCode: languageCode,
        accessToken: accessToken,
        force: true,
      );
      final owned = {
        for (final year in years)
          year: work.then(
            (rows) => rows[year] ?? const <CalendarHolidayRecord>[],
          ),
      };
      for (final year in years) {
        _yearCache['$languageCode:$year'] = owned[year]!;
      }
      bool current(int year) =>
          date == _cacheUtcDate &&
          identical(owned[year], _yearCache['$languageCode:$year']);
      try {
        // Attach handlers to each derived read, including when no other caller
        // joins the refresh, then persist only years we still own.
        final result = await Future.wait(owned.values);
        unawaited(
          _saveDeviceHolidays(languageCode, {
            for (var i = 0; i < years.length; i++)
              if (current(years[i])) years[i]: result[i],
          }),
        );
        return [for (final rows in result) ...rows];
      } catch (_) {
        for (final year in years.where(current)) {
          final key = '$languageCode:$year';
          if (before[year] case final prior?) {
            _yearCache[key] = prior;
          } else {
            _yearCache.remove(key);
          }
        }
        rethrow;
      }
    }
    final missing = [
      for (final year in years)
        if (!_yearCache.containsKey('$languageCode:$year')) year,
    ];
    Future<Map<int, List<CalendarHolidayRecord>>>? batch;
    final owned = <String, Future<List<CalendarHolidayRecord>>>{};
    if (missing.isNotEmpty) {
      batch = _loadHolidayYearBatch(
        years: missing,
        languageCode: languageCode,
        accessToken: accessToken,
        isCurrent: (year) => identical(
          _yearCache['$languageCode:$year'],
          owned['$languageCode:$year'],
        ),
      );
      for (final year in missing) {
        final key = '$languageCode:$year';
        _yearCache[key] = owned[key] = batch.then(
          (rows) => rows[year] ?? const [],
        );
      }
    }
    try {
      final rows = await Future.wait([
        for (final year in years) _yearCache['$languageCode:$year']!,
      ], eagerError: true);
      return [for (final row in rows) ...row];
    } catch (_) {
      if (batch != null) {
        for (final year in missing) {
          final key = '$languageCode:$year';
          final request = _yearCache[key];
          if (identical(request, owned[key])) _yearCache.remove(key);
        }
      }
      rethrow;
    }
  }

  static Future<Map<int, List<CalendarHolidayRecord>>> _loadHolidayYearBatch({
    required List<int> years,
    required String languageCode,
    required String accessToken,
    required bool Function(int) isCurrent,
  }) async {
    final cacheDate = _cacheUtcDate;
    final cached = await RepositoryExternalCache().holidayYears(
      years: years,
      language: languageCode,
    );
    final rows = <int, List<CalendarHolidayRecord>>{
      for (final row in cached)
        row['year'] as int: ModelCalendarHolidays.parseRows(
          row['items'] as List,
        ),
    };
    final allCached =
        cached.length == years.length &&
        cached.every((row) => row['cached'] == true);
    final allFresh = cached.every((row) => row['fresh'] == true);
    if (allCached) {
      unawaited(
        _saveDeviceHolidays(languageCode, {
          for (final entry in rows.entries)
            if (isCurrent(entry.key)) entry.key: entry.value,
        }),
      );
      if (!allFresh) {
        unawaited(() async {
          try {
            final refreshed = await _refreshHolidayYears(
              years: years,
              languageCode: languageCode,
              accessToken: accessToken,
            );
            if (cacheDate != _cacheUtcDate) return;
            final accepted = <int, List<CalendarHolidayRecord>>{};
            for (final year in years) {
              final key = '$languageCode:$year';
              if (isCurrent(year)) {
                final records =
                    refreshed[year] ?? const <CalendarHolidayRecord>[];
                _yearCache[key] = Future.value(records);
                accepted[year] = records;
              }
            }
            unawaited(_saveDeviceHolidays(languageCode, accepted));
          } catch (error, stackTrace) {
            logger.w(
              'Holiday background refresh failed; keeping cached dates',
              error: error,
              stackTrace: stackTrace,
            );
          }
        }());
      }
      return rows;
    }
    final fresh = await _refreshHolidayYears(
      years: years,
      languageCode: languageCode,
      accessToken: accessToken,
    );
    unawaited(
      _saveDeviceHolidays(languageCode, {
        for (final entry in fresh.entries)
          if (isCurrent(entry.key)) entry.key: entry.value,
      }),
    );
    return fresh;
  }

  static Future<Map<int, List<CalendarHolidayRecord>>> _refreshHolidayYears({
    required List<int> years,
    required String languageCode,
    required String accessToken,
    bool force = false,
  }) async {
    return RepositoryCalendarHolidayRefresh(apiCloud).fetchYears(
      years: years,
      languageCode: languageCode,
      accessToken: accessToken,
      force: force,
    );
  }
}
