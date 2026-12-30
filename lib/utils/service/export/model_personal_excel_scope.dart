import 'package:life_pilot/local_storage/local_data_store.dart';

/// Describes the existing Excel projection, not a complete backup.
final class PersonalExcelScope {
  PersonalExcelScope(this.storage, Iterable<String> resources)
    : resources = Set.unmodifiable(resources);

  final DataStorageLocation storage;
  final Set<String> resources;
  static const format = 'Excel (.xlsx)';
}
