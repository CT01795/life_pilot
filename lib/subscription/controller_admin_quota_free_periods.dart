import 'package:life_pilot/subscription/model_quota_free_period.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerAdminQuotaFreePeriods extends SafeChangeNotifier {
  ControllerAdminQuotaFreePeriods(this._read);

  final Future<List<QuotaFreePeriod>> Function() _read;
  final _reads = RefreshRequestCoordinator();
  int _revision = 0;
  List<QuotaFreePeriod> periods = const [];
  bool loading = false;
  bool loaded = false;
  bool failed = false;

  Future<void> load({bool force = false}) {
    if (notifierDisposed) return Future.value();
    if (force && _reads.isRunning) _revision++;
    return _reads.run(_load, force: force);
  }

  Future<void> _load() async {
    if (notifierDisposed) return;
    final revision = ++_revision;
    bool current() => !notifierDisposed && _revision == revision;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      if (!current()) return;
      final rows = await _read();
      if (!current()) return;
      periods = List.unmodifiable(rows);
      loaded = true;
    } catch (_) {
      if (current()) failed = true;
    } finally {
      if (current()) {
        loading = false;
        notifyListeners();
      }
    }
  }
}
