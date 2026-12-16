import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'model_family_handbook.dart';
import 'model_family_templates.dart';
import 'repository_family_vault.dart';
import 'service_family_export.dart';

final class ControllerFamilyHandbook extends ChangeNotifier {
  ControllerFamilyHandbook({
    required this._repository,
    required this._authorized,
    required this._exportFile,
    this._confirmAccess,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RepositoryFamilyVault _repository;
  final Future<String?> Function(String, Uint8List) _exportFile;
  final bool Function() _authorized;
  final Future<void> Function()? _confirmAccess;
  final DateTime Function() _now;
  FamilyStorage location = FamilyStorage.device;
  FamilyHandbookStorageStatus storageStatus =
      FamilyHandbookStorageStatus.checking;
  bool get supportsCloud => _repository.supportsCloud;
  bool? hasVault;
  bool cleanupPending = false;
  List<FamilyRecordIndex>? _index;
  List<FamilyRecordIndex>? get index => _index;
  bool busy = false;
  bool _disposed = false;
  int _scope = 0;

  void lock() {
    _scope++;
    _index = null;
    _repository.clearSessionKey();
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
    storageStatus = FamilyHandbookStorageStatus.checking;
    hasVault = null;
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
      final found = await _repository.exists(location);
      guard();
      hasVault = found;
      if (!found) _clearUnlockedData();
      storageStatus = FamilyHandbookStorageStatus.available;
    } catch (_) {
      guard();
      _clearUnlockedData();
      storageStatus = FamilyHandbookStorageStatus.readFailed;
    }
  }

  void _clearUnlockedData() {
    _index = null;
    _repository.clearSessionKey();
  }

  Future<void> create(String password) => _run((guard) async {
    _requireCleanupChoice();
    await _repository.create(location, password, guard);
    guard();
    hasVault = true;
    _index = const [];
  });

  Future<void> unlockIndex(String password) => _run((guard) async {
    final result = await _repository.list(location, password, guard);
    guard();
    _index = List.unmodifiable(result);
  });

  Future<void> refreshIndex() => _run((guard) async {
    final result = await _repository.list(location, null, guard);
    guard();
    _index = List.unmodifiable(result);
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
    _index = null;
    _repository.clearSessionKey();
    super.dispose();
  }
}
