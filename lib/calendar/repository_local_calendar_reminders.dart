import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';

/// Looks up only events that may still have a reminder on this device.
final class RepositoryLocalCalendarReminders {
  const RepositoryLocalCalendarReminders(this._store);

  final LocalDataStore _store;

  Future<Set<String>> completedIds({
    required String owner,
    required Set<String> pending,
  }) => _store.existingRecordIds(
    owner: owner,
    resource: TableNames.calendarEvents,
    ids: pending,
    matches: (row) => row['is_completed'] == true,
  );
}
