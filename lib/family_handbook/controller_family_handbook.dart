import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'model_family_handbook.dart';
import 'model_family_templates.dart';
import 'repository_family_vault.dart';
import 'service_family_export.dart';

final class ControllerFamilyHandbook extends ChangeNotifier {
  ControllerFamilyHandbook({
    required this.repository,
    required this.authorized,
    required this.exportFile,
    this.confirmAccess,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RepositoryFamilyVault repository;
  final Future<String?> Function(String, Uint8List) exportFile;
  final bool Function() authorized;
  final Future<void> Function()? confirmAccess;
  final DateTime Function() _now;
  FamilyStorage location = FamilyStorage.device;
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
    repository.clearSessionKey();
    if (!_disposed) notifyListeners();
  }

  Future<T> _run<T>(Future<T> Function(FamilyGuard) work) async {
    final scope = _scope;
    void guard() {
      if (_disposed || !authorized() || scope != _scope) {
        throw const FamilyVaultException(FamilyVaultError.unavailable);
      }
    }

    guard();
    if (busy) throw const FamilyVaultException(FamilyVaultError.unavailable);
    busy = true;
    notifyListeners();
    try {
      guard();
      await confirmAccess?.call();
      guard();
      final result = await work(guard);
      guard();
      return result;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> load() => _run((guard) async {
    final setting = await repository.preferences.read();
    guard();
    if (location != setting.storage) {
      _index = null;
      repository.clearSessionKey();
    }
    location = setting.storage;
    cleanupPending = setting.pending != null;
    hasVault = null;
    final found = await repository.exists(location);
    guard();
    hasVault = found;
  });

  Future<void> create(String password) => _run((guard) async {
    _requireCleanupChoice();
    await repository.create(location, password, guard);
    guard();
    hasVault = true;
    _index = const [];
  });

  Future<void> unlockIndex(String password) => _run((guard) async {
    final result = await repository.list(location, password, guard);
    guard();
    _index = List.unmodifiable(result);
  });

  Future<FamilyRecord> read(FamilyRecordIndex entry, String password) =>
      _run((guard) => repository.read(location, password, entry, guard));

  Future<void> save({
    required String password,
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
      id: previous?.id ?? const Uuid().v4(),
      templateId: previous?.templateId ?? template.id,
      recordDate: date,
      recordMinute: minute,
      dateUncertain: dateUncertain,
      createdAt: previous?.createdAt ?? clock,
      updatedAt: clock,
      values: values,
    );
    final saved = await repository.save(
      location,
      password,
      record,
      previous?.version,
      guard,
    );
    guard();
    if (_index case final old?) {
      _index = List.unmodifiable(
        <FamilyRecordIndex>[
          for (final row in old)
            if (row.id != saved.id) row,
          saved,
        ]..sort(compareFamilyRecords),
      );
    }
  });

  Future<void> delete(FamilyRecordIndex entry, String password) =>
      _run((guard) async {
        _requireCleanupChoice();
        await repository.delete(location, password, entry, guard);
        guard();
        if (_index case final old?) {
          _index = List.unmodifiable(old.where((row) => row.id != entry.id));
        }
      });

  Future<void> switchStorage(FamilyStorage target, String password) =>
      _run((guard) async {
        await repository.switchStorage(target, password, guard);
        guard();
        repository.clearSessionKey();
        location = target;
        final setting = await repository.preferences.read();
        guard();
        cleanupPending = setting.pending != null;
        _index = null;
        hasVault = null;
        final exists = await repository.exists(location);
        guard();
        hasVault = exists;
      });

  Future<void> retryCleanup(String password) => _run((guard) async {
    await repository.retryCleanup(password, guard);
    final setting = await repository.preferences.read();
    guard();
    cleanupPending = setting.pending != null;
  });

  Future<void> keepOldCopy() => _run((guard) async {
    await repository.keepOldCopy(guard);
    guard();
    cleanupPending = false;
  });

  void _requireCleanupChoice() {
    if (cleanupPending) {
      throw const FamilyVaultException(FamilyVaultError.cleanup);
    }
  }

  Future<String?> export({
    required String password,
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
    final records = await repository.exportRecords(
      location,
      password,
      guard,
      id: id,
      includes: section == null && filterDay == null
          ? null
          : (row) => matches(row.templateId, row.recordDate),
    );
    final selected = records.where(
      (record) =>
          (id == null || record.id == id) &&
          matches(record.templateId, record.recordDate),
    );
    if (selected.isEmpty) {
      throw const FamilyVaultException(FamilyVaultError.empty);
    }
    final file = buildFamilyExport(selected, format);
    guard();
    try {
      return await exportFile(file.filename, file.bytes);
    } finally {
      file.bytes.fillRange(0, file.bytes.length, 0);
    }
  });

  @override
  void dispose() {
    _disposed = true;
    _scope++;
    _index = null;
    repository.clearSessionKey();
    super.dispose();
  }
}
