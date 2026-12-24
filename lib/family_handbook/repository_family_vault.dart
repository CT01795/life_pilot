import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as hashes;
import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart';
import 'package:uuid/uuid.dart';

import 'model_family_handbook.dart';
import 'model_family_recovery.dart';
import 'family_password_derivation_native.dart'
    if (dart.library.js_interop) 'family_password_derivation_web.dart';

typedef FamilyJson = Map<String, dynamic>;
typedef FamilyGuard = void Function();

enum FamilyStorage { device, cloud }

enum FamilyVaultError {
  password,
  locked,
  missing,
  conflict,
  unavailable,
  empty,
  cleanup,
  secureBrowserRequired,
}

typedef FamilyMove = ({
  String vault,
  String sourceVersion,
  String destinationVersion,
});
typedef FamilyStoragePreference = ({
  FamilyStorage storage,
  String? receipt,
  FamilyMove? pending,
});

class FamilyVaultException implements Exception {
  const FamilyVaultException(this.reason);
  final FamilyVaultError reason;
}

abstract interface class FamilyVaultStore {
  Future<FamilyJson?> header();
  Future<List<FamilyJson>> index(FamilyGuard guard);
  Future<FamilyJson?> record(String id);
  Future<FamilyJson?> snapshot();
  Future<bool> replace(
    String? expected,
    FamilyJson snapshot,
    FamilyGuard guard,
  );
  Future<bool> removeVault({
    required String vault,
    required String version,
    required FamilyGuard guard,
  });
  Future<bool> mutate({
    required String vault,
    required String id,
    required String? expected,
    required FamilyJson? entry,
    required FamilyGuard guard,
  });
}

abstract interface class FamilyVaultPreferences {
  Future<FamilyStoragePreference> read();

  /// Record only the selected location if this device still has no handbook
  /// and no outstanding move. The check and write must be atomic.
  Future<bool> selectCloudWhenDeviceEmpty(FamilyGuard guard);

  Future<void> write(
    FamilyStorage storage,
    FamilyGuard guard, {
    FamilyMove? pending,
  });
}

/// Only ciphertext crosses a storage adapter. Authentication and encryption
/// are independent of the device database and the Life Pilot host.
final class RepositoryFamilyVault {
  static const _backgroundIndexThreshold = 64;

  RepositoryFamilyVault(
    this.owner,
    this.device,
    this.preferences, {
    this.cloud,
  });
  final String owner;
  final FamilyVaultStore device;
  final FamilyVaultStore? cloud;
  final FamilyVaultPreferences preferences;
  bool get supportsCloud => cloud != null;
  _FamilySessionKey? _sessionKey;
  int _keyEpoch = 0;
  int _keyDerivations = 0;
  _PreparedFamilyIndex? _preparedIndex;

  @visibleForTesting
  int get keyDerivations => _keyDerivations;

  /// Clear process-local material when leaving or locking the handbook.
  void clearSessionKey() {
    _preparedIndex = null;
    _keyEpoch++;
    _sessionKey?.wipe();
    _sessionKey = null;
  }

  /// Overlap storage latency with password entry. This retains ciphertext
  /// only, for one prompt, and never derives or stores a key here.
  VoidCallback prepareIndex(FamilyStorage location, FamilyGuard guard) =>
      _prepareIndex(location, guard);

  /// Reuse the header from the existence check instead of fetching it again
  /// to start a speculative read. [list] still checks a fresh header.
  Future<VoidCallback?> probeAndPrepareIndex(
    FamilyStorage location,
    FamilyGuard guard,
  ) async {
    guard();
    final header = await _store(location).header();
    guard();
    return header == null
        ? null
        : _prepareIndex(location, guard, header: header);
  }

  VoidCallback _prepareIndex(
    FamilyStorage location,
    FamilyGuard guard, {
    FamilyJson? header,
  }) {
    final store = _store(location);
    final token = Object();
    void active() {
      guard();
      if (!identical(_preparedIndex?.token, token)) {
        throw const FamilyVaultException(FamilyVaultError.unavailable);
      }
    }

    final readHeader = Future<FamilyJson?>.microtask(() async {
      try {
        active();
        final value = header ?? await store.header();
        active();
        return value;
      } catch (_) {
        return null;
      }
    });
    final rows = readHeader.then<List<FamilyJson>?>((value) async {
      if (value == null) return null;
      try {
        active();
        final rows = await store.index(active);
        active();
        return rows;
      } catch (_) {
        // A failed speculative read must not affect the real unlock.
        return null;
      }
    });

    _preparedIndex = (
      location: location,
      token: token,
      header: readHeader,
      rows: rows,
    );
    return () {
      if (identical(_preparedIndex?.token, token)) _preparedIndex = null;
    };
  }

  Future<Uint8List> _deriveForVault(String password, Uint8List salt) {
    _keyDerivations++;
    return _derive(password, salt);
  }

  void _rememberKey(FamilyJson header, String password, Uint8List key) {
    _sessionKey?.wipe();
    _sessionKey = _FamilySessionKey(header, password, key);
  }

  FamilyVaultStore _store(FamilyStorage location) => switch (location) {
    FamilyStorage.device => device,
    FamilyStorage.cloud =>
      cloud ?? (throw const FamilyVaultException(FamilyVaultError.unavailable)),
  };

  Future<bool> exists(FamilyStorage location) async =>
      await _store(location).header() != null;

  /// Adopt an existing cloud handbook without using any snapshot write,
  /// migration, or cleanup operation.
  Future<List<FamilyRecordIndex>> openExistingCloud(
    String password,
    FamilyGuard guard,
  ) async {
    try {
      final rows = await list(FamilyStorage.cloud, password, guard);
      guard();
      if (!await preferences.selectCloudWhenDeviceEmpty(guard)) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      guard();
      return rows;
    } catch (_) {
      clearSessionKey();
      rethrow;
    }
  }

  Future<void> create(
    FamilyStorage location,
    String password,
    FamilyGuard guard,
  ) => _createWithRecords(location, password, guard, const []);

  /// Source must already be unlocked. A separate vault uses the normal
  /// create-only write, so an existing destination can never be replaced.
  Future<void> copyUnlockedTo(
    FamilyStorage location,
    RepositoryFamilyVault destination,
    String newPassword,
    FamilyGuard guard,
  ) async {
    guard();
    if (identical(this, destination) ||
        await destination.exists(FamilyStorage.device)) {
      throw const FamilyVaultException(FamilyVaultError.conflict);
    }
    guard();
    final records = await exportRecords(location, guard);
    guard();
    await destination._createWithRecords(
      FamilyStorage.device,
      newPassword,
      guard,
      records,
      rememberSession: false,
    );
  }

  Future<void> _createWithRecords(
    FamilyStorage location,
    String password,
    FamilyGuard guard,
    List<FamilyRecord> records, {
    bool rememberSession = true,
    String? vault,
    String? expected,
    String? recoveredFrom,
  }) async {
    if (password.runes.length < 12 || password.trim().isEmpty) {
      throw const FamilyVaultException(FamilyVaultError.password);
    }
    guard();
    final store = _store(location);
    final id = vault ?? const Uuid().v4();
    final salt = _randomBytes(24);
    final epoch = _keyEpoch;
    final key = await _deriveForVault(password, salt);
    try {
      guard();
      final header = {
        'vault': id,
        'version': const Uuid().v4(),
        'salt': base64Encode(salt),
        'proof': _seal(key, '$id/proof', {'schema': 1}),
        'recoveryEligible': true,
        'recoveredFrom': ?recoveredFrom,
      };
      final entries = <FamilyJson>[];
      final frame = Stopwatch()..start();
      for (final record in records) {
        guard();
        entries.add(_encodeRecord(id, key, record));
        if (frame.elapsedMilliseconds >= 8) {
          await Future<void>.delayed(Duration.zero);
          guard();
          frame.reset();
        }
      }
      if (!await store.replace(expected, {
        'header': header,
        'entries': entries,
      }, guard)) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      guard();
      if (rememberSession && epoch == _keyEpoch) {
        _rememberKey(header, password, key);
      }
    } finally {
      _wipe(key);
    }
  }

  /// Build a snapshot using two independent factors. The service never sees
  /// the device-wrapped key or the encrypted records.
  Future<FamilyRecoveryBackup> createRecoveryBackup(
    FamilyStorage location,
    String fingerprint,
    Future<String> Function(String id, String vault) register,
    Future<Uint8List> Function(Uint8List secret) wrapForDevice,
    FamilyGuard guard,
  ) async {
    guard();
    final snapshot = await _store(location).snapshot();
    final header = _header(snapshot);
    if (header?['recoveryEligible'] != true && !owner.endsWith('/copy-v1')) {
      throw const FamilyVaultException(FamilyVaultError.unavailable);
    }
    return _readWithKey(header, null, guard, (vault, key) async {
      final id = const Uuid().v4();
      final descriptor = FamilyRecoveryBackup(
        id: id,
        vault: vault,
        revision: header!['version'] as String,
        fingerprint: fingerprint,
        cloud: location == FamilyStorage.cloud,
        createdAt: DateTime.now().toUtc(),
        envelope: '',
      );
      final records = <FamilyJson>[];
      final frame = Stopwatch()..start();
      for (final raw in snapshot!['entries'] as List) {
        records.add(
          _openEntry(key, vault, FamilyJson.from(raw as Map), 'body'),
        );
        if (frame.elapsedMilliseconds >= 8) {
          await Future<void>.delayed(Duration.zero);
          guard();
          frame.reset();
        }
      }
      final secret = _randomBytes(32);
      try {
        final sealed = _seal(secret, '${descriptor.scope}/records', {
          'records': records,
        });
        final wrapped = await wrapForDevice(secret);
        guard();
        final factor = _factor(await register(id, vault));
        try {
          guard();
          return FamilyRecoveryBackup(
            id: id,
            vault: vault,
            revision: descriptor.revision,
            fingerprint: fingerprint,
            cloud: descriptor.cloud,
            createdAt: descriptor.createdAt,
            envelope: _seal(factor, '${descriptor.scope}/gate', {
              'wrapped': base64Encode(wrapped),
              'sealed': sealed,
            }),
          );
        } finally {
          _wipe(factor);
        }
      } finally {
        _wipe(secret);
      }
    });
  }

  Future<void> restoreRecoveryBackup(
    FamilyStorage location,
    FamilyRecoveryBackup backup,
    String releasedFactor,
    Future<Uint8List> Function(Uint8List wrapped) unwrapOnDevice,
    String password,
    FamilyGuard guard,
  ) async {
    guard();
    final setting = await preferences.read();
    guard();
    if ((setting.storage != location && location != FamilyStorage.cloud) ||
        setting.pending != null ||
        backup.cloud != (location == FamilyStorage.cloud)) {
      throw const FamilyVaultException(FamilyVaultError.conflict);
    }
    final existing = await _store(location).header();
    guard();
    // Never recreate a missing cloud vault or overwrite a newer revision.
    if ((existing == null && backup.cloud) ||
        (existing != null &&
            (existing['vault'] != backup.vault ||
                existing['version'] != backup.revision))) {
      throw const FamilyVaultException(FamilyVaultError.conflict);
    }
    final factor = _factor(releasedFactor);
    late final FamilyJson payload;
    try {
      payload = _open(factor, '${backup.scope}/gate', backup.envelope);
    } finally {
      _wipe(factor);
    }
    guard();
    final secret = await unwrapOnDevice(
      base64Decode(payload['wrapped'] as String),
    );
    try {
      guard();
      final data = _open(
        secret,
        '${backup.scope}/records',
        payload['sealed'] as String,
      );
      final records = (data['records'] as List)
          .map((raw) => FamilyRecord.fromJson(FamilyJson.from(raw as Map)))
          .toList();
      if (records.map((record) => record.id).toSet().length != records.length) {
        throw const FormatException('Invalid recovery records');
      }
      await _createWithRecords(
        location,
        password,
        guard,
        records,
        rememberSession: false,
        vault: backup.vault,
        expected: existing?['version'] as String?,
        recoveredFrom: backup.id,
      );
      clearSessionKey();
    } finally {
      _wipe(secret);
    }
  }

  Future<bool> recoveryAlreadySaved(
    FamilyRecoveryBackup backup,
    FamilyGuard guard,
  ) async {
    guard();
    final header = await _store(
      backup.cloud ? FamilyStorage.cloud : FamilyStorage.device,
    ).header();
    guard();
    return header?['vault'] == backup.vault &&
        header?['recoveredFrom'] == backup.id;
  }

  Uint8List _factor(String value) {
    if (!RegExp(r'^[0-9a-f-]{72}$').hasMatch(value)) {
      throw const FormatException('Invalid recovery authorization');
    }
    return Uint8List.fromList(
      hashes.sha256
          .convert(utf8.encode('family-recovery-gate-v1/$value'))
          .bytes,
    );
  }

  Future<T> _readWithKey<T>(
    FamilyJson? header,
    String? password,
    FamilyGuard guard,
    Future<T> Function(String vault, Uint8List key) read,
  ) async {
    guard();
    if (header == null) {
      throw const FamilyVaultException(FamilyVaultError.missing);
    }
    final vault = header['vault'] as String;
    final epoch = _keyEpoch;
    // Only a matching password can take the fast path. Wrong attempts still
    // pay the full derivation cost, just as they would in a locked session.
    final cached = _sessionKey?.matchingKey(header, password);
    if (cached == null && password == null) {
      clearSessionKey();
      throw const FamilyVaultException(FamilyVaultError.locked);
    }
    final key =
        cached ??
        await _deriveForVault(
          password!,
          base64Decode(header['salt'] as String),
        );
    try {
      guard();
      try {
        if (_open(key, '$vault/proof', header['proof'] as String)['schema'] !=
            1) {
          throw const FormatException('Unsupported vault version');
        }
      } catch (_) {
        throw const FamilyVaultException(FamilyVaultError.password);
      }
      final value = await read(vault, key);
      guard();
      if (cached == null && password != null && epoch == _keyEpoch) {
        _rememberKey(header, password, key);
      }
      return value;
    } finally {
      _wipe(key);
    }
  }

  Future<List<FamilyRecordIndex>> list(
    FamilyStorage location,
    String? password,
    FamilyGuard guard,
  ) async {
    final store = _store(location);
    guard();
    var cancelled = false;
    void reading() {
      guard();
      if (cancelled) {
        throw const FamilyVaultException(FamilyVaultError.unavailable);
      }
    }

    // Only encrypted summaries are prefetched. The password proof must still
    // succeed before a single summary is decrypted or returned.
    final prepared = password == null ? null : _preparedIndex;
    final header = store.header();
    Future<List<FamilyJson>> readRows() async {
      if (prepared != null && prepared.location == location) {
        final currentHeader = await header;
        final previousHeader = await prepared.header;
        if (previousHeader != null &&
            mapEquals(previousHeader, currentHeader)) {
          final rows = await prepared.rows;
          reading();
          if (rows != null) return rows;
        }
        if (identical(_preparedIndex?.token, prepared.token)) {
          _preparedIndex = null;
        }
      }
      reading();
      return store.index(reading);
    }

    final prefetched = readRows()
        .then<({List<FamilyJson>? rows, Object? error, StackTrace? trace})>(
          (rows) => (rows: rows, error: null, trace: null),
          onError: (Object error, StackTrace trace) =>
              (rows: null, error: error, trace: trace),
        );
    try {
      return await _readWithKey(await header, password, reading, (
        vault,
        key,
      ) async {
        final response = await prefetched;
        reading();
        if (response.error case final error?) {
          Error.throwWithStackTrace(error, response.trace!);
        }
        final rows = response.rows!;
        if (!kIsWeb && rows.length >= _backgroundIndexThreshold) {
          // This runs only after the password proof has been verified. Use a
          // short-lived copy, rather than sending the repository or session.
          final workerKey = Uint8List.fromList(key);
          try {
            final result = await compute(_decodeIndexInBackground, (
              owner: owner,
              vault: vault,
              key: workerKey,
              rows: rows,
            ), debugLabel: 'family-handbook-index');
            reading();
            return result;
          } finally {
            _wipe(workerKey);
          }
        }
        final result = <FamilyRecordIndex>[];
        final seen = <String>{};
        final eventDates = <String, DateTime>{};
        final frame = Stopwatch()..start();
        for (final entry in rows) {
          final id = entry['id'] as String;
          if (seen.add(id)) {
            result.add(_decodeIndexRow(owner, vault, key, entry, eventDates));
          }
          if (frame.elapsedMilliseconds >= 8) {
            await Future<void>.delayed(Duration.zero);
            reading();
            frame.reset();
          }
        }
        sortFamilyRecordIndex(result);
        return result;
      });
    } finally {
      cancelled = true;
      if (prepared != null &&
          identical(_preparedIndex?.token, prepared.token)) {
        _preparedIndex = null;
      }
    }
  }

  Future<FamilyRecord> read(
    FamilyStorage location,
    FamilyRecordIndex entry,
    FamilyGuard guard,
  ) async {
    final store = _store(location);
    return _withUnlockedKey(guard, (vault, key) async {
      guard();
      final row = await store.record(entry.id);
      guard();
      if (row == null ||
          row['id'] != entry.id ||
          row['version'] != entry.version) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      return FamilyRecord.fromJson(_openEntry(key, vault, row, 'body'));
    });
  }

  Future<T> _withUnlockedKey<T>(
    FamilyGuard guard,
    Future<T> Function(String vault, Uint8List key) action,
  ) async {
    guard();
    final session = _sessionKey;
    if (session == null) {
      throw const FamilyVaultException(FamilyVaultError.locked);
    }
    // The unlocked key was verified against the vault proof. GCM still
    // authenticates the owner, vault, entry ID and revision of this one row.
    final key = session.copyKey();
    try {
      final result = await action(session.vault, key);
      guard();
      return result;
    } finally {
      _wipe(key);
    }
  }

  Future<FamilyRecordIndex> save(
    FamilyStorage location,
    FamilyRecord record,
    String? expected,
    FamilyGuard guard,
  ) async {
    final store = _store(location);
    return _readWithKey(await store.header(), null, guard, (vault, key) async {
      final row = _encodeRecord(vault, key, record);
      if (!await store.mutate(
        vault: vault,
        id: record.id,
        expected: expected,
        entry: row,
        guard: guard,
      )) {
        // Repeating a create after a lost response must not write a new row.
        if (expected == null) {
          final existing = await store.record(record.id);
          guard();
          if (existing != null) {
            final prior = FamilyRecord.fromJson(
              _openEntry(key, vault, existing, 'body'),
            );
            if (prior.templateId == record.templateId &&
                familyDateKey(prior.recordDate) ==
                    familyDateKey(record.recordDate) &&
                prior.recordMinute == record.recordMinute &&
                prior.dateUncertain == record.dateUncertain &&
                mapEquals(prior.values, record.values)) {
              return _index(existing, prior.toJson());
            }
          }
        }
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      return _index(row, record.toJson());
    });
  }

  FamilyJson _encodeRecord(String vault, Uint8List key, FamilyRecord record) {
    final version = const Uuid().v4();
    final aad = '$vault/${record.id}/$version';
    final body = record.toJson();
    return {
      'id': record.id,
      'version': version,
      'index': _seal(key, '$aad/index', {...body}..remove('values')),
      'body': _seal(key, '$aad/body', body),
    };
  }

  Future<void> delete(
    FamilyStorage location,
    FamilyRecordIndex entry,
    FamilyGuard guard,
  ) async {
    final store = _store(location);
    await _readWithKey(await store.header(), null, guard, (vault, _) async {
      if (!await store.mutate(
        vault: vault,
        id: entry.id,
        expected: entry.version,
        entry: null,
        guard: guard,
      )) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
    });
  }

  Future<List<FamilyRecord>> exportRecords(
    FamilyStorage location,
    FamilyGuard guard, {
    String? id,
    bool Function(FamilyRecordIndex)? includes,
  }) async {
    final store = _store(location);
    if (id != null) {
      return _withUnlockedKey(guard, (vault, key) async {
        final row = await store.record(id);
        guard();
        if (row == null || row['id'] != id) return <FamilyRecord>[];
        if (includes != null &&
            !includes(_index(row, _openEntry(key, vault, row, 'index')))) {
          return <FamilyRecord>[];
        }
        return [FamilyRecord.fromJson(_openEntry(key, vault, row, 'body'))];
      });
    }
    final snapshot = await store.snapshot();
    return _readWithKey(_header(snapshot), null, guard, (vault, key) async {
      final records = <FamilyRecord>[];
      final frame = Stopwatch()..start();
      for (final raw in snapshot!['entries'] as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        if (includes == null ||
            includes(_index(row, _openEntry(key, vault, row, 'index')))) {
          records.add(
            FamilyRecord.fromJson(_openEntry(key, vault, row, 'body')),
          );
        }
        if (frame.elapsedMilliseconds >= 8) {
          await Future<void>.delayed(Duration.zero);
          guard();
          frame.reset();
        }
      }
      return records;
    });
  }

  /// First verifies a complete destination snapshot, then records the switch
  /// before attempting any source cleanup. Cleanup is conditional on the exact
  /// source revision and can be retried if the app is interrupted.
  Future<void> switchStorage(
    FamilyStorage target,
    String? password,
    FamilyGuard guard,
  ) async {
    guard();
    final preference = await preferences.read();
    if (preference.pending != null) {
      throw const FamilyVaultException(FamilyVaultError.cleanup);
    }
    if (preference.storage == target) return;
    final destination = _store(target);
    final source = _store(preference.storage);
    final copy = await source.snapshot();
    guard();
    final previousCopy = await destination.snapshot();
    final existing = _header(previousCopy);
    guard();
    final header = _header(copy);
    if (header == null) {
      if (existing != null) {
        await _readWithKey(existing, password, guard, (_, _) async {});
      }
      await preferences.write(target, guard);
      return;
    }
    final version = header['version'] as String;
    await _readWithKey(header, password, guard, (vault, _) async {
      if (existing != null &&
          (existing['vault'] != vault ||
              (existing['version'] != preference.receipt &&
                  !_sameContents(copy!, previousCopy!)))) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      // Rotate even for an identical copy: simultaneous moves in opposite
      // directions cannot both delete the revision originally read.
      final destinationVersion = const Uuid().v4();
      final moved = <String, dynamic>{
        'header': {...header, 'version': destinationVersion},
        'entries': copy!['entries'],
      };
      if (!await destination.replace(
        existing?['version'] as String?,
        moved,
        guard,
      )) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      final confirmed = await destination.snapshot();
      final original = await source.header();
      if (confirmed == null ||
          _header(confirmed)?['version'] != destinationVersion ||
          !_sameContents(moved, confirmed) ||
          original?['vault'] != vault ||
          original?['version'] != version) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      final pending = (
        vault: vault,
        sourceVersion: version,
        destinationVersion: destinationVersion,
      );
      await preferences.write(target, guard, pending: pending);
      await _finishCleanup(target, pending, guard);
    });
  }

  Future<void> retryCleanup(FamilyGuard guard) async {
    guard();
    final preference = await preferences.read();
    final pending = preference.pending;
    if (pending == null) return;
    final destination = await _store(preference.storage).header();
    await _readWithKey(destination, null, guard, (vault, _) async {
      if (vault != pending.vault) {
        throw const FamilyVaultException(FamilyVaultError.conflict);
      }
      await _finishCleanup(preference.storage, pending, guard);
    });
  }

  Future<void> keepOldCopy(FamilyGuard guard) async {
    guard();
    final preference = await preferences.read();
    if (preference.pending != null) {
      await preferences.write(preference.storage, guard);
    }
  }

  Future<void> _finishCleanup(
    FamilyStorage target,
    FamilyMove pending,
    FamilyGuard guard,
  ) async {
    try {
      final preference = await preferences.read();
      if (preference.storage != target || preference.pending != pending) return;
      final destination = await _store(target).header();
      final source = _store(
        target == FamilyStorage.device
            ? FamilyStorage.cloud
            : FamilyStorage.device,
      );
      final original = await source.header();
      guard();
      if (destination?['vault'] != pending.vault ||
          (original != null &&
              (destination?['version'] != pending.destinationVersion ||
                  original['vault'] != pending.vault ||
                  original['version'] != pending.sourceVersion ||
                  !await source.removeVault(
                    vault: pending.vault,
                    version: pending.sourceVersion,
                    guard: guard,
                  )))) {
        return; // Keep both copies when either side changed.
      }
      await preferences.write(target, guard);
    } catch (_) {
      // The verified destination is already selected. Leave the cleanup ticket
      // intact on network errors or interruption; never retry a mismatched row.
      guard();
    }
  }

  static bool _sameContents(FamilyJson left, FamilyJson right) {
    final a = _header(left)!;
    final b = _header(right)!;
    for (final field in ['vault', 'salt', 'proof']) {
      if (a[field] != b[field]) return false;
    }
    final expected = {
      for (final entry in left['entries'] as List) (entry as Map)['id']: entry,
    };
    final received = right['entries'] as List;
    if (expected.length != received.length) return false;
    for (final entry in received.cast<Map>()) {
      final original = expected.remove(entry['id']);
      if (original == null) return false;
      for (final field in ['version', 'index', 'body']) {
        if (original[field] != entry[field]) return false;
      }
    }
    return expected.isEmpty;
  }

  static FamilyJson? _header(FamilyJson? snapshot) => snapshot == null
      ? null
      : Map<String, dynamic>.from(snapshot['header'] as Map);

  static List<FamilyRecordIndex> _decodeIndexInBackground(
    ({String owner, String vault, Uint8List key, List<FamilyJson> rows}) job,
  ) {
    try {
      final seen = <String>{};
      final eventDates = <String, DateTime>{};
      final result = [
        for (final entry in job.rows)
          if (seen.add(entry['id'] as String))
            _decodeIndexRow(job.owner, job.vault, job.key, entry, eventDates),
      ];
      sortFamilyRecordIndex(result);
      return result;
    } finally {
      _wipe(job.key);
    }
  }

  static FamilyRecordIndex _decodeIndexRow(
    String owner,
    String vault,
    Uint8List key,
    FamilyJson entry,
    Map<String, DateTime> eventDates,
  ) => _index(
    entry,
    _openForOwner(
      owner,
      key,
      '$vault/${entry['id']}/${entry['version']}/index',
      entry['index'] as String,
    ),
    eventDates: eventDates,
  );

  static FamilyRecordIndex _index(
    FamilyJson entry,
    FamilyJson meta, {
    Map<String, DateTime>? eventDates,
  }) {
    final day = meta['recordDate'] as String;
    final created = meta['createdAt'] as String;
    final updated = meta['updatedAt'] as String;
    final createdAt = parseFamilyRecordTimestamp(created);
    return (
      id: entry['id'] as String,
      templateId: meta['template'] as String,
      recordDate:
          eventDates?.putIfAbsent(day, () => parseFamilyRecordDay(day)) ??
          parseFamilyRecordDay(day),
      recordMinute: meta['recordMinute'] as int?,
      dateUncertain: meta['dateUncertain'] == true,
      createdAt: createdAt,
      updatedAt: updated == created
          ? createdAt
          : parseFamilyRecordTimestamp(updated),
      version: entry['version'] as String,
    );
  }

  FamilyJson _openEntry(
    Uint8List key,
    String vault,
    FamilyJson entry,
    String kind,
  ) => _open(
    key,
    '$vault/${entry['id']}/${entry['version']}/$kind',
    entry[kind] as String,
  );

  String _seal(Uint8List key, String scope, FamilyJson body) {
    final nonce = _randomBytes(12);
    final input = Uint8List.fromList(utf8.encode(jsonEncode(body)));
    try {
      final cipher = GCMBlockCipher(AESEngine())
        ..init(
          true,
          AEADParameters(KeyParameter(key), 128, nonce, _aad(owner, scope)),
        );
      return base64Encode([...nonce, ...cipher.process(input)]);
    } finally {
      _wipe(input);
    }
  }

  FamilyJson _open(Uint8List key, String scope, String sealed) =>
      _openForOwner(owner, key, scope, sealed);

  static FamilyJson _openForOwner(
    String owner,
    Uint8List key,
    String scope,
    String sealed,
  ) {
    final bytes = base64Decode(sealed);
    if (bytes.length < 28) throw const FormatException('Invalid vault record');
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(
          KeyParameter(key),
          128,
          bytes.sublist(0, 12),
          _aad(owner, scope),
        ),
      );
    final plain = cipher.process(bytes.sublist(12));
    try {
      return Map<String, dynamic>.from(jsonDecode(utf8.decode(plain)) as Map);
    } finally {
      _wipe(plain);
    }
  }

  static Uint8List _aad(String owner, String scope) =>
      Uint8List.fromList(utf8.encode('family-handbook-v1/$owner/$scope'));
}

typedef _PreparedFamilyIndex = ({
  FamilyStorage location,
  Object token,
  Future<FamilyJson?> header,
  Future<List<FamilyJson>?> rows,
});

/// Kept only in this repository's live session, never written to storage.
/// The tag compares what the user just typed; it does not retain the password.
final class _FamilySessionKey {
  _FamilySessionKey(FamilyJson header, String password, Uint8List key)
    : _vault = header['vault'] as String,
      _salt = header['salt'] as String,
      _proof = header['proof'] as String,
      _key = Uint8List.fromList(key) {
    _tag = _passwordTag(password);
  }

  final String _vault, _salt, _proof;
  final Uint8List _key;
  final Uint8List _verifierKey = _randomBytes(32);
  late final Uint8List _tag;
  String get vault => _vault;
  Uint8List copyKey() => Uint8List.fromList(_key);

  Uint8List? matchingKey(FamilyJson header, String? password) {
    if (_vault != header['vault'] ||
        _salt != header['salt'] ||
        _proof != header['proof']) {
      return null;
    }
    if (password == null) return Uint8List.fromList(_key);
    if (password.isEmpty || password.runes.length > 256) return null;
    final candidate = _passwordTag(password);
    try {
      var diff = 0;
      for (var i = 0; i < _tag.length; i++) {
        diff |= _tag[i] ^ candidate[i];
      }
      return diff == 0 ? Uint8List.fromList(_key) : null;
    } finally {
      _wipe(candidate);
    }
  }

  Uint8List _passwordTag(String password) {
    final input = Uint8List.fromList(utf8.encode(password));
    try {
      return (HMac(
        SHA256Digest(),
        64,
      )..init(KeyParameter(_verifierKey))).process(input);
    } finally {
      _wipe(input);
    }
  }

  void wipe() {
    _wipe(_key);
    _wipe(_verifierKey);
    _wipe(_tag);
  }
}

Uint8List _randomBytes(int count) {
  final random = Random.secure();
  return Uint8List.fromList(List.generate(count, (_) => random.nextInt(256)));
}

void _wipe(Uint8List data) => data.fillRange(0, data.length, 0);

Future<Uint8List> _derive(String password, Uint8List salt) async {
  if (password.isEmpty || password.runes.length > 256) {
    throw const FamilyVaultException(FamilyVaultError.password);
  }
  try {
    return await deriveFamilyPasswordKey(password, salt);
  } on UnsupportedError {
    throw const FamilyVaultException(FamilyVaultError.secureBrowserRequired);
  }
}
