import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'controller_family_recovery.dart';
import 'model_family_handbook.dart';
import 'model_family_templates.dart';
import 'repository_family_vault.dart';
import 'service_family_export.dart';

enum FamilyHandbookMoveAvailability {
  ready,
  unlockRequired,
  cleanupPending,
  signInRequired,
  openCloudInstead,
  unavailable,
}

final class ControllerFamilyHandbook extends ChangeNotifier {
  ControllerFamilyHandbook({
    required this._repository,
    required this._authorized,
    required this._exportFile,
    this._confirmAccess,
    this._copyDestination,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RepositoryFamilyVault _repository;
  final RepositoryFamilyVault? _copyDestination;
  bool get supportsCopy => _copyDestination != null;
  bool hasDeviceCopy = false;
  final Future<String?> Function(String, Uint8List) _exportFile;
  final bool Function() _authorized;
  final Future<void> Function()? _confirmAccess;
  final DateTime Function() _now;
  FamilyStorage location = FamilyStorage.device;
  FamilyHandbookStorageStatus storageStatus =
      FamilyHandbookStorageStatus.checking;
  bool get supportsCloud => _repository.supportsCloud;
  FamilyStorage get moveTarget => location == FamilyStorage.device
      ? FamilyStorage.cloud
      : FamilyStorage.device;
  FamilyHandbookMoveAvailability get moveAvailability {
    if (!supportsCloud) return FamilyHandbookMoveAvailability.signInRequired;
    if (cleanupPending) return FamilyHandbookMoveAvailability.cleanupPending;
    if (hasExistingCloudHandbook) {
      return FamilyHandbookMoveAvailability.openCloudInstead;
    }
    if (busy ||
        storageStatus != FamilyHandbookStorageStatus.available ||
        hasVault == null) {
      return FamilyHandbookMoveAvailability.unavailable;
    }
    return hasVault == true && index == null
        ? FamilyHandbookMoveAvailability.unlockRequired
        : FamilyHandbookMoveAvailability.ready;
  }

  bool get canRetryCleanup => supportsCloud && cleanupPending && !busy;
  bool? hasVault;
  bool _existingCloud = false;
  bool get hasExistingCloudHandbook =>
      _existingCloud &&
      location == FamilyStorage.device &&
      hasVault == false &&
      !cleanupPending;
  bool cleanupPending = false;
  List<FamilyRecordIndex>? _index;
  List<FamilyRecordIndex>? get index => _index;
  bool busy = false;
  bool _disposed = false;
  int _scope = 0;
  VoidCallback? _cancelEarlyIndex;
  Timer? _earlyIndexExpiry;

  void lock() {
    _scope++;
    _clearUnlockedData();
    if (!_disposed) notifyListeners();
  }

  Future<T> _run<T>(Future<T> Function(FamilyGuard) work) async {
    final scope = _scope;
    void guard() {
      if (_disposed || !_authorized() || scope != _scope) {
        throw const FamilyVaultException(FamilyVaultError.unavailable);
      }
    }

    guard();
    if (busy) throw const FamilyVaultException(FamilyVaultError.unavailable);
    busy = true;
    notifyListeners();
    try {
      guard();
      await _confirmAccess?.call();
      guard();
      final result = await work(guard);
      guard();
      return result;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> load() => _run(_readStorage);

  Future<void> _readStorage(FamilyGuard guard) async {
    _takeEarlyIndex()?.call();
    storageStatus = FamilyHandbookStorageStatus.checking;
    hasVault = null;
    _existingCloud = false;
    final copy = _copyDestination;
    // A failure probing the independent copy must not hide the original.
    if (copy != null) {
      try {
        final exists = await copy.exists(FamilyStorage.device);
        guard();
        hasDeviceCopy = exists;
      } catch (_) {
        guard();
      }
    }
    try {
      final setting = await _repository.preferences.read();
      guard();
      if (location != setting.storage) _clearUnlockedData();
      location = setting.storage;
      cleanupPending = setting.pending != null;
      if (location == FamilyStorage.cloud && !supportsCloud) {
        _clearUnlockedData();
        storageStatus = FamilyHandbookStorageStatus.cloudSignInRequired;
        return;
      }
      final bool found;
      if (_index == null && !cleanupPending) {
        final cancel = await _repository.probeAndPrepareIndex(location, guard);
        try {
          guard();
        } catch (_) {
          cancel?.call();
          rethrow;
        }
        found = cancel != null;
        if (cancel != null) {
          _cancelEarlyIndex = cancel;
          _earlyIndexExpiry = Timer(
            const Duration(seconds: 30),
            () => _takeEarlyIndex()?.call(),
          );
        }
      } else {
        found = await _repository.exists(location);
      }
      guard();
      hasVault = found;
      if (!found) _clearUnlockedData();
      if (!found &&
          location == FamilyStorage.device &&
          supportsCloud &&
          !cleanupPending) {
        // Read only the header of this account's cloud handbook, and only
        // after the local store has confirmed that it is empty.
        final exists = await _repository.exists(FamilyStorage.cloud);
        guard();
        _existingCloud = exists;
      }
      storageStatus = FamilyHandbookStorageStatus.available;
    } catch (_) {
      guard();
      _clearUnlockedData();
      storageStatus = FamilyHandbookStorageStatus.readFailed;
    }
  }

  void _clearUnlockedData() {
    _takeEarlyIndex()?.call();
    _index = null;
    _repository.clearSessionKey();
  }

  VoidCallback? _takeEarlyIndex() {
    _earlyIndexExpiry?.cancel();
    _earlyIndexExpiry = null;
    final cancel = _cancelEarlyIndex;
    _cancelEarlyIndex = null;
    return cancel;
  }

  Future<void> create(String password) => _run((guard) async {
    _requireCleanupChoice();
    if (hasExistingCloudHandbook ||
        storageStatus != FamilyHandbookStorageStatus.available) {
      throw const FamilyVaultException(FamilyVaultError.unavailable);
    }
    await _repository.create(location, password, guard);
    guard();
    hasVault = true;
    _index = const [];
  });

  Future<void> openExistingCloud(String password) => _run((guard) async {
    if (!hasExistingCloudHandbook ||
        storageStatus != FamilyHandbookStorageStatus.available) {
      throw const FamilyVaultException(FamilyVaultError.unavailable);
    }
    final rows = await _repository.openExistingCloud(password, guard);
    guard();
    _existingCloud = false;
    location = FamilyStorage.cloud;
    hasVault = true;
    _index = UnmodifiableListView(rows);
  });

  Future<void> unlockIndex(String password) => _run((guard) async {
    final cancel = _takeEarlyIndex();
    try {
      final result = await _repository.list(location, password, guard);
      guard();
      _index = UnmodifiableListView(result);
    } finally {
      cancel?.call();
    }
  });

  Future<void> copyAsNew(String password) => _run((guard) async {
    final destination = _copyDestination;
    if (destination == null) {
      throw const FamilyVaultException(FamilyVaultError.unavailable);
    }
    if (_index == null) {
      throw const FamilyVaultException(FamilyVaultError.locked);
    }
    _requireCleanupChoice();
    await _repository.copyUnlockedTo(location, destination, password, guard);
    guard();
    hasDeviceCopy = true;
  });

  Future<void> prepareRecoveryBackup(
    ControllerFamilyRecovery recovery,
    Uint8List publicKey,
  ) => _run((guard) async {
    _requireCleanupChoice();
    if (_index == null) {
      throw const FamilyVaultException(FamilyVaultError.locked);
    }
    return recovery.prepare(location, publicKey, guard);
  });

  VoidCallback prepareUnlockIndex() {
    if (_disposed ||
        !_authorized() ||
        busy ||
        hasVault != true ||
        _index != null ||
        (location == FamilyStorage.cloud && !supportsCloud)) {
      return () {};
    }
    final ready = _takeEarlyIndex();
    if (ready != null) return ready;
    final scope = _scope;
    final storage = location;
    var cancelled = false;
    VoidCallback? cancelRead;
    void guard() {
      if (cancelled ||
          _disposed ||
          !_authorized() ||
          scope != _scope ||
          location != storage) {
        throw const FamilyVaultException(FamilyVaultError.unavailable);
      }
    }

    Future<void> start() async {
      try {
        await _confirmAccess?.call();
        guard();
        if (!busy) cancelRead = _repository.prepareIndex(storage, guard);
      } catch (_) {
        // The normal unlock performs its own access checks and reports errors.
      }
    }

    unawaited(start());
    return () {
      cancelled = true;
      cancelRead?.call();
    };
  }

  Future<void> refreshIndex() => _run((guard) async {
    final result = await _repository.list(location, null, guard);
    guard();
    _index = UnmodifiableListView(result);
  });

  Future<FamilyRecord> read(FamilyRecordIndex entry) =>
      _run((guard) => _repository.read(location, entry, guard));

  Future<void> save({
    String? draftId,
    required FamilyTemplate template,
    required DateTime date,
    int? minute,
    required bool dateUncertain,
    required Map<String, String> input,
    FamilyRecordIndex? previous,
  }) => _run((guard) async {
    _requireCleanupChoice();
    final clock = _now();
    final values = {
      for (final group in template.groups)
        for (final field in group.fields)
          if (input[field.id]?.trim() case final value? when value.isNotEmpty)
            field.id: value,
    };
    if (values.isEmpty) {
      throw const FamilyVaultException(FamilyVaultError.empty);
    }
    final record = FamilyRecord(
      id: previous?.id ?? draftId ?? const Uuid().v4(),
      templateId: previous?.templateId ?? template.id,
      recordDate: date,
      recordMinute: minute,
      dateUncertain: dateUncertain,
      createdAt: previous?.createdAt ?? clock,
      updatedAt: clock,
      values: values,
    );
    final saved = await _repository.save(
      location,
      record,
      previous?.version,
      guard,
    );
    guard();
    if (_index case final old?) {
      final next = <FamilyRecordIndex>[
        for (final row in old)
          if (row.id != saved.id) row,
      ];
      var start = 0;
      var end = next.length;
      while (start < end) {
        final middle = start + ((end - start) ~/ 2);
        if (compareFamilyRecords(next[middle], saved) < 0) {
          start = middle + 1;
        } else {
          end = middle;
        }
      }
      next.insert(start, saved);
      _index = List.unmodifiable(next);
    }
  });

  Future<void> delete(FamilyRecordIndex entry) => _run((guard) async {
    _requireCleanupChoice();
    await _repository.delete(location, entry, guard);
    guard();
    if (_index case final old?) {
      _index = List.unmodifiable(old.where((row) => row.id != entry.id));
    }
  });

  Future<void> switchStorage(FamilyStorage target, [String? password]) =>
      _run((guard) async {
        await _repository.switchStorage(target, password, guard);
        guard();
        location = target;
        await _readStorage(guard);
        if (_index == null) _repository.clearSessionKey();
      });

  Future<void> retryCleanup() => _run((guard) async {
    await _repository.retryCleanup(guard);
    final setting = await _repository.preferences.read();
    guard();
    cleanupPending = setting.pending != null;
  });

  Future<void> keepOldCopy() => _run((guard) async {
    await _repository.keepOldCopy(guard);
    guard();
    cleanupPending = false;
  });

  void _requireCleanupChoice() {
    if (cleanupPending) {
      throw const FamilyVaultException(FamilyVaultError.cleanup);
    }
  }

  Future<String?> export({
    required FamilyExportFormat format,
    int? section,
    DateTime? date,
    String? id,
  }) => _run((guard) async {
    final filterDay = date == null ? null : familyDateKey(date);
    bool matches(String templateId, DateTime recordDate) =>
        (section == null ||
            familyTemplatesById[templateId]?.section == section) &&
        (filterDay == null || familyDateKey(recordDate) == filterDay);
    final records = await _repository.exportRecords(
      location,
      guard,
      id: id,
      includes: section == null && filterDay == null
          ? null
          : (row) => matches(row.templateId, row.recordDate),
    );
    if (records.isEmpty) {
      throw const FamilyVaultException(FamilyVaultError.empty);
    }
    final file = buildFamilyExport(records, format);
    guard();
    try {
      return await _exportFile(file.filename, file.bytes);
    } finally {
      file.bytes.fillRange(0, file.bytes.length, 0);
    }
  });

  @override
  void dispose() {
    _disposed = true;
    _scope++;
    _clearUnlockedData();
    super.dispose();
  }
}
