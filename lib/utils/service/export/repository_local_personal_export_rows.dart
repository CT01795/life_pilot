import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';

/// Reads the same bounded Excel projection for both local access modes.
final class RepositoryLocalPersonalExportRows {
  const RepositoryLocalPersonalExportRows(this._store);

  final LocalDataStore _store;

  Future<List<Map<String, dynamic>>> read({
    required String owner,
    required Iterable<String> resources,
    Iterable<String> fields = RepositoryPersonalExportRows.fields,
    required Future<void> Function() confirmAccess,
    void Function(String)? requireResource,
  }) async {
    Future<void> check(String resource) async {
      await confirmAccess();
      requireResource?.call(resource);
    }

    final rows = <Map<String, dynamic>>[];
    for (final resource in resources) {
      String? cursor;
      do {
        await check(resource);
        final page = await _store.readLocalExportPage(
          owner: owner,
          resource: resource,
          fields: fields,
          afterId: cursor,
        );
        await check(resource);
        rows.addAll(page.rows);
        cursor = page.nextId;
      } while (cursor != null);
    }
    await confirmAccess();
    return rows;
  }
}
