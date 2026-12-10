import 'package:life_pilot/auth/service_account_security.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerRegistrationStorage extends SafeChangeNotifier {
  ControllerRegistrationStorage(this._service, this._isCurrent);

  final ServiceAccountSecurity _service;
  final bool Function() _isCurrent;
  DataStorageLocation? saved;
  DataStorageLocation? selected;
  bool busy = false;
  bool failed = false;

  bool get _active => !notifierDisposed && _isCurrent();

  void select(DataStorageLocation value) {
    if (!_active || busy || saved == null) return;
    selected = value;
    failed = false;
    notifyListeners();
  }

  Future<void> load() => _run(_service.readNewAccountStorage);

  Future<void> save() async {
    final value = selected;
    if (value == null || saved == value) return;
    await _run(() => _service.saveNewAccountStorage(value));
  }

  Future<void> _run(Future<DataStorageLocation> Function() action) async {
    if (!_active || busy) return;
    busy = true;
    failed = false;
    notifyListeners();
    try {
      if (!_active) return;
      final value = await action();
      if (_active) saved = selected = value;
    } catch (_) {
      if (_active) failed = true;
    } finally {
      busy = false;
      if (_active) notifyListeners();
    }
  }
}
