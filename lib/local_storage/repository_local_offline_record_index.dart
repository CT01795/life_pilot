import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:sembast/sembast.dart';

/// Maintains the small offline list projection alongside each authoritative
/// record. Existing data is indexed lazily for the requested owner/resource.
abstract final class RepositoryLocalOfflineRecordIndex {
  static final _summaries = stringMapStoreFactory.store(
    'offline_record_summaries',
  );
  static final _ready = stringMapStoreFactory.store(
    'offline_record_summary_index',
  );

  static Filter _scope(String owner, [String? resource]) => Filter.and([
    Filter.equals('owner', owner),
    if (resource != null) Filter.equals('resource', resource),
  ]);

  static Future<void> put(
    DatabaseClient db, {
    required String key,
    required String owner,
    required String resource,
    required String id,
    required Map data,
    required String updatedAt,
  }) async {
    final kind = OfflineRecordKind.byResource[resource];
    if (kind == null) return;
    await _summaries.record(key).put(db, {
      'owner': owner,
      'resource': resource,
      'data': kind.preview(id, data),
      if (kind == OfflineRecordKind.memories)
        'search_data': ModelOfflineMemorySearch.projection(data),
      'updated_at': updatedAt,
    });
  }

  static Future<void> delete(
    DatabaseClient db,
    String key,
    String resource,
  ) async {
    if (OfflineRecordKind.byResource.containsKey(resource)) {
      await _summaries.record(key).delete(db);
    }
  }

  static Future<void> deleteOwner(DatabaseClient db, String owner) async {
    final finder = Finder(filter: _scope(owner));
    await _summaries.delete(db, finder: finder);
    await _ready.delete(db, finder: finder);
  }

  static Future<List<Map<String, dynamic>>> read(
    Database db, {
    required StoreRef<String, Map<String, Object?>> records,
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    required int offset,
    required int? limit,
    bool Function(Map data)? matchesSearch,
  }) async {
    if (offset < 0 ||
        (limit != null && limit < 1) ||
        !OfflineRecordKind.byResource.containsKey(resource)) {
      throw ArgumentError('Invalid offline record page');
    }
    return db.transaction((txn) async {
      final scope = _scope(owner, resource);
      final ready = _ready.record('$owner::$resource');
      final kind = OfflineRecordKind.byResource[resource]!;
      final version = kind == OfflineRecordKind.memories
          ? 3
          : kind.isEntry
          ? 3
          : kind.isLedger
          ? 2
          : 1;
      final current = await ready.get(txn);
      if (current == null || (current['version'] ?? 1) != version) {
        const batchSize = 64;
        String? lastId;
        while (true) {
          final batch = await records.find(
            txn,
            finder: Finder(
              filter: Filter.and([
                scope,
                if (lastId != null) Filter.greaterThan('id', lastId),
              ]),
              sortOrders: [SortOrder('id')],
              limit: batchSize,
            ),
          );
          for (final row in batch) {
            final data = row.value['data'];
            final id = row.value['id'];
            if (data is! Map || id is! String) continue;
            await put(
              txn,
              key: row.key,
              owner: owner,
              resource: resource,
              id: id,
              data: data,
              updatedAt: row.value['updated_at']?.toString() ?? '',
            );
          }
          if (batch.length < batchSize) break;
          final next = batch.last.value['id'];
          if (next is! String || next == lastId) {
            throw const FormatException('Invalid offline index cursor');
          }
          lastId = next;
        }
        await ready.put(txn, {
          'owner': owner,
          'resource': resource,
          'version': version,
        });
      }

      final summaries = await _summaries.find(
        txn,
        finder: Finder(
          filter: Filter.and([
            scope,
            Filter.custom((row) {
              final value = row.value as Map?;
              final data = value?['data'];
              if (data is! Map || !matches(data)) return false;
              if (matchesSearch == null) return true;
              final search = value?['search_data'];
              return search is Map && matchesSearch(search);
            }),
          ]),
          sortOrders: [
            if (kind == OfflineRecordKind.memories)
              SortOrder('data.start_date', false),
            SortOrder('updated_at', false),
            SortOrder('data.id'),
          ],
          offset: offset,
          limit: limit,
        ),
      );
      return List.unmodifiable([
        for (final summary in summaries)
          Map<String, dynamic>.unmodifiable(summary.value['data']! as Map),
      ]);
    });
  }
}
