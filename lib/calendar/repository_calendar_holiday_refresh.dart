import 'package:life_pilot/calendar/model_calendar_holidays.dart';
import 'package:life_pilot/utils/service/service_cloud_api.dart';

class RepositoryCalendarHolidayRefresh {
  const RepositoryCalendarHolidayRefresh(this._api);

  final ServiceCloudApi _api;

  Future<Map<int, List<CalendarHolidayRecord>>> fetchYears({
    required Iterable<int> years,
    required String languageCode,
    required String accessToken,
    bool force = false,
  }) async {
    final orderedYears = years.toSet().toList()..sort();
    return {
      for (final year in orderedYears)
        year: await _fetchYear(year, languageCode, accessToken, force: force),
    };
  }

  Future<List<CalendarHolidayRecord>> _fetchYear(
    int year,
    String languageCode,
    String accessToken, {
    required bool force,
  }) async {
    // The deployed service accepts at most 366 days per request.
    final data = await _api.post('/external/holidays', {
      'start': DateTime.utc(year, 1, 1).toIso8601String(),
      'end': DateTime.utc(year + 1, 1, 1).toIso8601String(),
      'language_code': languageCode,
      if (force) 'force': true,
    }, bearerToken: accessToken);
    if (data is! Map || data['items'] is! List) {
      throw const FormatException('Invalid holiday refresh response');
    }
    return ModelCalendarHolidays.parseRows(
      data['items'] as List,
    ).where((record) => record.date.year == year).toList(growable: false);
  }
}
