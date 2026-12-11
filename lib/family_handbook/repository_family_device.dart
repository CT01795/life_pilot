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
  static final _preferences = stringMapStoreFactory.store(
    'independent_storage',
  );
  RecordRef<String, FamilyJson> get _header => _headers.record(owner);
  RecordRef<String, FamilyJson> _entry(String id) =>
      _records.record('$owner/$id');
  Finder get _own => Finder(filter: Filter.equals('owner', owner));

  @override
  Future<FamilyJson?> header() async => _header.get(await database);

  @override
  Future<List<FamilyJson>> index(FamilyGuard guard) async {
    final db = await database;
    guard();
    final rows = await _records.find(db, finder: _own);
    guard();
    return [
      for (final row in rows)
        Map<String, dynamic>.from(row.value)
          ..remove('owner')
          ..remove('body'),
    ];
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
    for (final item in snapshot['entries'] as List) {
      final row = Map<String, dynamic>.from(item as Map);
      await _entry(row['id'] as String).put(tx, {...row, 'owner': owner});
    }
    await _header.put(tx, Map<String, dynamic>.from(snapshot['header'] as Map));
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
    await _header.put(tx, {...current, 'version': const Uuid().v4()});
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
