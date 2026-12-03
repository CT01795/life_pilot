import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef VersionedGameCatalog = ({
  String version,
  List<Map<String, dynamic>> rows,
});

/// Store the version and complete catalog in one row so a partial write
/// cannot advertise a current version.
class RepositoryVersionedGameCatalog {
  const RepositoryVersionedGameCatalog(this.store);
  final LocalDataStore store;
  static const _legacyResource = 'local_game_list_cache';
  static const _legacyVersion = 'legacy:unverified';
  static final _latest = Expando<Map<String, Object>>();
  static final _writes = Expando<Map<String, Future<void>>>();

  Future<VersionedGameCatalog?> read(String owner) async {
    final row = await store.readGameCatalogSnapshot(owner);
    final version = row?['version'];
    final rows = row?['rows'];
    if (version is! String ||
        version.isEmpty ||
        rows is! List ||
        rows.any((row) => row is! Map || row['id'] == null)) {
      return null;
    }
    return (
      version: version,
      rows: rows.map((row) => Map<String, dynamic>.from(row as Map)).toList(),
    );
  }

  Future<void> write(
    String owner,
    VersionedGameCatalog catalog, {
    void Function()? ensureCurrent,
  }) => store.writeGameCatalogSnapshot(
    owner,
    version: catalog.version,
    rows: catalog.rows,
    assertActive: ensureCurrent,
  );

  bool isVerified(VersionedGameCatalog catalog) =>
      catalog.version != _legacyVersion;

  /// Upgrade old installations lazily, even when the device is offline.
  /// A provisional snapshot is playable, but never claims a server version.
  Future<VersionedGameCatalog?> readAvailable(
    String owner, {
    required void Function() ensureCurrent,
  }) async {
    final cached = await read(owner);
    ensureCurrent();
    if (cached != null) return cached;
    final legacy = await store.list(owner: owner, resource: _legacyResource);
    ensureCurrent();
    final rows = [
      for (final row in legacy)
        if (parseStringValue(row['id']).isNotEmpty) row,
    ];
    if (rows.isEmpty) return read(owner);
    final key = owner.trim().toLowerCase();
    return _enqueueWrite(key, () async {
      final saved = await read(owner);
      ensureCurrent();
      if (saved != null) return saved;
      final snapshot = (version: _legacyVersion, rows: rows);
      try {
        await write(owner, snapshot, ensureCurrent: ensureCurrent);
      } catch (_) {
        // Read-only local plans and storage errors must not hide an existing bank.
        ensureCurrent();
        return snapshot;
      }
      ensureCurrent();
      return snapshot;
    });
  }

  Future<T> _enqueueWrite<T>(String key, Future<T> Function() action) async {
    final writes = _writes[store] ??= {};
    final previous = writes[key];
    Future<T> persist() async {
      try {
        await previous;
      } catch (_) {
        // A previous rejected write cannot block the next one.
      }
      return action();
    }

    final operation = persist();
    final saving = writes[key] = operation.then<void>((_) {});
    try {
      await saving;
      return await operation;
    } finally {
      if (identical(writes[key], saving)) writes.remove(key);
    }
  }

  /// Reads rows and revision from the same server snapshot. A matching
  /// version does not download or rewrite the catalog.
  Future<
    ({VersionedGameCatalog catalog, Map<String, dynamic>? dashboardSetting})
  >
  refresh(
    SupabaseClient client,
    String owner, {
    required void Function() ensureCurrent,
    bool requirePersistence = true,
  }) async {
    final key = owner.trim().toLowerCase();
    final requests = _latest[store] ??= {};
    final request = requests[key] = Object();
    void current() {
      ensureCurrent();
      if (!identical(requests[key], request)) {
        throw StateError('Game catalog refresh superseded');
      }
    }

    try {
      final cached = await read(owner);
      current();
      final knownVersion = cached != null && isVerified(cached)
          ? cached.version
          : null;
      final setup = await client.rpc(
        'get_my_cloud_transfer_setup',
        params: {'p_catalog_version': knownVersion},
      );
      current();
      if (setup is! Map) throw const FormatException('Invalid transfer setup');
      final version = setup['catalog_version'];
      final rows = setup['game_rows'];
      final setting = setup['dashboard_setting'];
      if (version is! String ||
          version.isEmpty ||
          (rows == null && knownVersion != version) ||
          (rows != null && rows is! List)) {
        throw const FormatException('Invalid game catalog version response');
      }
      if (setting != null && setting is! Map) {
        throw const FormatException('Invalid transfer dashboard settings');
      }
      var catalog = cached;
      if (rows is List) {
        final gameRows = List<Map<String, dynamic>>.from(rows);
        if (gameRows.any((row) => parseStringValue(row['id']).isEmpty)) {
          throw const FormatException('Invalid game catalog row');
        }
        final snapshot = (version: version, rows: gameRows);
        try {
          await _enqueueWrite(key, () async {
            current();
            await write(owner, snapshot, ensureCurrent: current);
          });
        } catch (_) {
          current();
          if (requirePersistence) rethrow;
        }
        catalog = snapshot;
      }
      current();
      return (
        catalog: catalog!,
        dashboardSetting: setting == null
            ? null
            : Map<String, dynamic>.from(setting as Map),
      );
    } finally {
      if (identical(requests[key], request)) requests.remove(key);
    }
  }
}
