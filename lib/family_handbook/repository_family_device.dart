import 'package:sembast/sembast.dart';
import 'package:uuid/uuid.dart';

import 'repository_family_vault.dart';

final class RepositoryFamilyDevice
    implements FamilyVaultStore, FamilyVaultPreferences {
  RepositoryFamilyDevice(this.database, this.owner);
  final Future<Database> database;
  final String owner;
  static final _headers = stringMapStoreFactory.store('vaults');
  static final _records = stringMapStoreFactory.store('entries');
  static final _summaries = stringMapStoreFactory.store('entry_summaries_v1');
  static final _summaryState = stringMapStoreFactory.store(
    'entry_summary_state_v1',
  );
  static final _preferences = stringMapStoreFactory.store(
    'independent_storage',
  );
  RecordRef<String, FamilyJson> get _header => _headers.record(owner);
  RecordRef<String, FamilyJson> _entry(String id) =>
      _records.record('$owner/$id');
  RecordRef<String, FamilyJson> _summary(String id) =>
      _summaries.record('$owner/$id');
  RecordRef<String, FamilyJson> get _summaryRevision =>
      _summaryState.record(owner);
  Finder get _own => Finder(filter: Filter.equals('owner', owner));
  FamilyJson _project(FamilyJson row) => _indexFields(row, owner: owner);
  static FamilyJson _indexFields(FamilyJson row, {String? owner}) => {
    'owner': ?owner,
    'id': row['id'],
    'version': row['version'],
    'index': row['index'],
  };

  Future<void> _clearSummaries(Transaction tx) async {
    await _summaries.delete(tx, finder: _own);
    await _summaryRevision.delete(tx);
  }

  @override
  Future<FamilyJson?> header() async => _header.get(await database);

  @override
  Future<List<FamilyJson>> index(FamilyGuard guard) async {
    final db = await database;
    guard();
    return db.transaction((tx) async {
      guard();
      final current = await _header.get(tx);
      final state = await _summaryRevision.get(tx);
      if (current == null) {
        if (state != null) await _clearSummaries(tx);
        return [];
      }
      // Existing installations and older writers may have no current
      // summary projection. Rebuild it once from the encrypted entries.
      if (state?['version'] != current['version']) {
        await _clearSummaries(tx);
        final entries = await _records.find(tx, finder: _own);
        final rows = <FamilyJson>[];
        const batchSize = 128;
        for (var offset = 0; offset < entries.length; offset += batchSize) {
          guard();
          final batch = entries.skip(offset).take(batchSize);
          final projected = [for (final entry in batch) _project(entry.value)];
          await _summaries
              .records([
                for (final row in projected) '$owner/${row['id'] as String}',
              ])
              .put(tx, projected);
          rows.addAll(projected.map(_indexFields));
        }
        await _summaryRevision.put(tx, {'version': current['version']});
        guard();
        return rows;
      }
      final rows = await _summaries.find(tx, finder: _own);
      guard();
      return [for (final row in rows) _indexFields(row.value)];
    });
  }

  @override
  Future<FamilyJson?> record(String id) async => _entry(id).get(await database);

  @override
  Future<FamilyJson?> snapshot() async =>
      (await database).transaction((tx) async {
        final current = await _header.get(tx);
        if (current == null) return null;
        return {
          'header': current,
          'entries': [
            for (final row in await _records.find(tx, finder: _own))
              Map<String, dynamic>.from(row.value)..remove('owner'),
          ],
        };
      });

  @override
  Future<bool> replace(
    String? expected,
    FamilyJson snapshot,
    FamilyGuard guard,
  ) async => (await database).transaction((tx) async {
    guard();
    final current = await _header.get(tx);
    if (current?['version'] != expected) return false;
    await _records.delete(tx, finder: _own);
    await _clearSummaries(tx);
    for (final item in snapshot['entries'] as List) {
      guard();
      final row = Map<String, dynamic>.from(item as Map);
      await _entry(row['id'] as String).put(tx, {...row, 'owner': owner});
      await _summary(row['id'] as String).put(tx, _project(row));
    }
    final header = Map<String, dynamic>.from(snapshot['header'] as Map);
    await _header.put(tx, header);
    await _summaryRevision.put(tx, {'version': header['version']});
    guard();
    return true;
  });

  @override
  Future<bool> removeVault({
    required String vault,
    required String version,
    required FamilyGuard guard,
  }) async => (await database).transaction((tx) async {
    guard();
    final current = await _header.get(tx);
    if (current?['vault'] != vault || current?['version'] != version) {
      return false;
    }
    await _records.delete(tx, finder: _own);
    await _clearSummaries(tx);
    await _header.delete(tx);
    guard();
    return true;
  });

  @override
  Future<bool> mutate({
    required String vault,
    required String id,
    required String? expected,
    required FamilyJson? entry,
    required FamilyGuard guard,
  }) async => (await database).transaction((tx) async {
    guard();
    final current = await _header.get(tx);
    final previous = await _entry(id).get(tx);
    if (current == null ||
        current['vault'] != vault ||
        previous?['version'] != expected) {
      return false;
    }
    if (entry == null) {
      await _entry(id).delete(tx);
    } else {
      await _entry(id).put(tx, {...entry, 'owner': owner});
    }
    final revision = const Uuid().v4();
    final state = await _summaryRevision.get(tx);
    if (state?['version'] == current['version']) {
      if (entry == null) {
        await _summary(id).delete(tx);
      } else {
        await _summary(id).put(tx, _project(entry));
      }
      await _summaryRevision.put(tx, {'version': revision});
    }
    await _header.put(tx, {...current, 'version': revision});
    guard();
    return true;
  });

  @override
  Future<FamilyStoragePreference> read() async {
    final row = await _preferences.record(owner).get(await database);
    final data = row?['pending'];
    return (
      storage: row?['storage'] == 'cloud'
          ? FamilyStorage.cloud
          : FamilyStorage.device,
      receipt: row?['receipt'] as String?,
      pending: data is Map
          ? (
              vault: data['vault'] as String,
              sourceVersion: data['sourceVersion'] as String,
              destinationVersion: data['destinationVersion'] as String,
            )
          : null,
    );
  }

  @override
  Future<bool> selectCloudWhenDeviceEmpty(FamilyGuard guard) async =>
      (await database).transaction((tx) async {
        guard();
        final preference = _preferences.record(owner);
        final current = await preference.get(tx);
        if (current?['storage'] == FamilyStorage.cloud.name ||
            current?['pending'] != null ||
            await _header.get(tx) != null) {
          return false;
        }
        guard();
        await preference.put(tx, {'storage': FamilyStorage.cloud.name});
        guard();
        return true;
      });

  @override
  Future<void> write(
    FamilyStorage storage,
    FamilyGuard guard, {
    FamilyMove? pending,
  }) async => (await database).transaction((tx) async {
    guard();
    await _preferences.record(owner).put(tx, {
      'storage': storage.name,
      if (pending != null)
        'pending': {
          'vault': pending.vault,
          'sourceVersion': pending.sourceVersion,
          'destinationVersion': pending.destinationVersion,
        },
    });
    guard();
  });
}
