import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/value_parser.dart';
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

  static final _links = stringMapStoreFactory.store('offline_event_ledgers');

  static String _linkKey(String owner, String resource, String eventId) =>
      jsonEncode([owner, resource, eventId]);

  static Future<void> _adjustLink(
    DatabaseClient db,
    String owner,
    String resource,
    Map? data,
    int delta,
  ) async {
    final eventId = data?['event_id'];
    final accountId = data?['account_id'];
    if (eventId is! String ||
        eventId.isEmpty ||
        accountId is! String ||
        accountId.isEmpty) {
      return;
    }
    final record = _links.record(_linkKey(owner, resource, eventId));
    final existing = await record.get(db);
    final counts = Map<String, int>.from(
      existing?['counts'] as Map? ?? const {},
    );
    final count = (counts[accountId] ?? 0) + delta;
    if (count <= 0) {
      counts.remove(accountId);
    } else {
      counts[accountId] = count;
    }
    if (counts.isEmpty) {
      await record.delete(db);
    } else {
      await record.put(db, {'owner': owner, 'counts': counts});
    }
  }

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
    final record = _summaries.record(key);
    final projection = kind.preview(id, data);
    if (kind.isEntry) {
      final existing = await record.get(db);
      final previous = existing?['data'] as Map?;
      if (previous?['event_id'] != projection['event_id'] ||
          previous?['account_id'] != projection['account_id']) {
        await _adjustLink(db, owner, resource, previous, -1);
        await _adjustLink(db, owner, resource, projection, 1);
      }
    }
    await record.put(db, {
      'owner': owner,
      'resource': resource,
      'data': projection,
      if (kind.isEntry) ...{
        'ledger_reserved':
            projection['primary_category'] == reservedRecordCategory ? 1 : 0,
        'ledger_date': tryParseDateTimeValue(
          projection['date'],
        )?.microsecondsSinceEpoch,
      },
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
      final record = _summaries.record(key);
      if (OfflineRecordKind.byResource[resource]!.isEntry) {
        final row = await record.get(db);
        final owner = row?['owner'];
        if (owner is String) {
          await _adjustLink(db, owner, resource, row?['data'] as Map?, -1);
        }
      }
      await record.delete(db);
    }
  }

  static Future<void> deleteOwner(DatabaseClient db, String owner) async {
    final finder = Finder(filter: _scope(owner));
    await _summaries.delete(db, finder: finder);
    await _ready.delete(db, finder: finder);
    await _links.delete(db, finder: finder);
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
    void Function(Map data)? onMatch,
    bool Function(Map data)? includeInPage,
  }) async {
    if (offset < 0 ||
        (limit != null && limit < 1) ||
        !OfflineRecordKind.byResource.containsKey(resource)) {
      throw ArgumentError('Invalid offline record page');
    }
    return db.transaction((txn) async {
      final kind = OfflineRecordKind.byResource[resource]!;
      final scope = _scope(owner, resource);
      await _ensureReady(txn, records, owner, resource);
      final filter = Filter.and([
        scope,
        Filter.custom((row) {
          final value = row.value as Map?;
          final data = value?['data'];
          if (data is! Map || !matches(data)) return false;
          if (matchesSearch == null) return true;
          final search = value?['search_data'];
          return search is Map && matchesSearch(search);
        }),
      ]);
      if (onMatch != null && limit != null) {
        // Keep the worst retained row at the head so a better one can replace
        // it without sorting every matching summary. Totals still see all rows.
        final capacity = offset + limit;
        int order(Map a, Map b) {
          if (kind.isEntry) return _ledgerEntryOrder(a, b);
          if (kind == OfflineRecordKind.memories) {
            final first = a['data']['start_date'];
            final second = b['data']['start_date'];
            final date = first is! String
                ? (second is! String ? 0 : 1)
                : second is! String
                ? -1
                : second.compareTo(first);
            if (date != 0) return date;
          }
          return _modifiedOrder(a, b);
        }

        final page =
            HeapPriorityQueue<RecordSnapshot<String, Map<String, Object?>>>(
              (a, b) => order(b.value, a.value),
            );
        await for (final summary in _summaries.stream(txn, filter: filter)) {
          final data = summary.value['data']! as Map;
          onMatch(data);
          if (includeInPage != null && !includeInPage(data)) continue;
          if (page.length < capacity) {
            page.add(summary);
          } else if (order(summary.value, page.first.value) < 0) {
            page.removeFirst();
            page.add(summary);
          }
        }
        final ordered = page.toUnorderedList()
          ..sort((a, b) => order(a.value, b.value));
        return _visibleRows(ordered.skip(offset));
      }
      final summaries = await _summaries.find(
        txn,
        finder: Finder(
          filter: filter,
          sortOrders: kind.isEntry
              ? [
                  SortOrder('ledger_reserved', false),
                  SortOrder('ledger_date', false),
                  SortOrder('data.id', false),
                ]
              : [
                  if (kind == OfflineRecordKind.memories)
                    SortOrder('data.start_date', false),
                  SortOrder('updated_at', false),
                  SortOrder('data.id'),
                ],
          offset: onMatch == null ? offset : null,
          limit: onMatch == null ? limit : null,
        ),
      );
      if (onMatch != null) {
        for (final summary in summaries) {
          onMatch(summary.value['data']! as Map);
        }
      }
      final visible = onMatch == null
          ? summaries
          : limit == null
          ? summaries.skip(offset)
          : summaries.skip(offset).take(limit);
      return _visibleRows(visible);
    });
  }

  static Future<OfflineMemoryPage> readMemoryPage(
    Database db, {
    required StoreRef<String, Map<String, Object?>> records,
    required String owner,
    required ModelOfflineMemorySearch search,
    required int offset,
    required int limit,
    String? city,
    Set<String>? cities,
    required bool includeCounts,
  }) async {
    final counts = <String, int>{};
    var total = 0;
    final selected = cities ?? {?city};
    bool matchesCity(Map row) =>
        selected.isEmpty ||
        selected.contains(ModelOfflineMemorySearch.cityOf(row));
    final rows = await read(
      db,
      records: records,
      owner: owner,
      resource: OfflineRecordKind.memories.resource,
      matches: (row) =>
          (includeCounts || matchesCity(row)) && search.matchesDates(row),
      matchesSearch: search.hasKeywords ? search.matchesKeywords : null,
      offset: offset,
      limit: limit,
      onMatch: includeCounts
          ? (row) {
              total++;
              final name = ModelOfflineMemorySearch.cityOf(row);
              if (name.isNotEmpty) {
                counts.update(name, (n) => n + 1, ifAbsent: () => 1);
              }
            }
          : null,
      includeInPage: includeCounts && selected.isNotEmpty ? matchesCity : null,
    );
    return (
      rows: rows,
      cityCounts: Map<String, int>.unmodifiable(counts),
      total: total,
    );
  }

  static int _ledgerEntryOrder(Map a, Map b) {
    final reserved = (b['ledger_reserved'] as int).compareTo(
      a['ledger_reserved'] as int,
    );
    if (reserved != 0) return reserved;
    final left = a['ledger_date'] as int?;
    final right = b['ledger_date'] as int?;
    final date = left == null
        ? (right == null ? 0 : 1)
        : (right == null ? -1 : right.compareTo(left));
    return date != 0
        ? date
        : (b['data']['id'] as String).compareTo(a['data']['id'] as String);
  }

  static int _modifiedOrder(Map a, Map b) {
    final updated = (b['updated_at'] as String? ?? '').compareTo(
      a['updated_at'] as String? ?? '',
    );
    if (updated != 0) return updated;
    return (a['data']['id'] as String).compareTo(b['data']['id'] as String);
  }

  static List<Map<String, dynamic>> _visibleRows(
    Iterable<RecordSnapshot<String, Map<String, Object?>>> summaries,
  ) => List.unmodifiable([
    for (final summary in summaries)
      Map<String, dynamic>.unmodifiable(summary.value['data']! as Map),
  ]);

  static Future<void> _ensureReady(
    DatabaseClient txn,
    StoreRef<String, Map<String, Object?>> records,
    String owner,
    String resource,
  ) async {
    final scope = _scope(owner, resource);
    final ready = _ready.record('$owner::$resource');
    final kind = OfflineRecordKind.byResource[resource]!;
    final version = kind == OfflineRecordKind.memories
        ? 5
        : kind.isEntry
        ? 5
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
  }

  static Future<List<String>> linkedAccounts(
    Database db, {
    required StoreRef<String, Map<String, Object?>> records,
    required String owner,
    required String resource,
    required String eventId,
  }) => db.transaction((txn) async {
    await _ensureReady(txn, records, owner, resource);
    final row = await _links
        .record(_linkKey(owner, resource, eventId))
        .get(txn);
    final counts = row?['counts'] as Map?;
    final candidates =
        counts?.keys.whereType<String>().toList(growable: false) ??
        const <String>[];
    if (candidates.length < 2) return candidates;
    final snapshots = await _summaries.find(
      txn,
      finder: Finder(
        filter: Filter.and([
          _scope(owner, resource),
          Filter.equals('data.event_id', eventId),
        ]),
      ),
    );
    return rankLinkedLedgerAccountIds(
      snapshots.map(
        (row) => Map<String, dynamic>.from(row.value['data'] as Map),
      ),
    );
  });
}
