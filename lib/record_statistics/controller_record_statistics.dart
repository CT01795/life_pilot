import 'dart:async';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/repository_local_statistics_account.dart';
import 'package:life_pilot/record_statistics/service_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';

class ControllerRecordStatistics extends SafeChangeNotifier {
  final ControllerAuth? auth;
  final ServiceOfflineRecordStatistics? offline;
  String? get _currentAccount => offline == null
      ? auth?.currentAccount
      : offline!.isActive
      ? offline!.profile.account
      : null;
  DataStorageLocation get _currentStorage =>
      auth?.preferredStorage ?? DataStorageLocation.local;
  int get _currentRevision => auth?.personalDataRevision ?? 0;
  final ServiceRecordStatistics service;
  final String accountId;
  final RecordStatisticsKind kind;
  final String? currency;
  final bool _history;
  final Duration requestTimeout;
  final String? _owner;
  String? _observedAccount;
  DataStorageLocation _storage;
  int _personalDataRevision;
  int _request = 0;
  ModelRecordStatistics? data;
  Object? error;
  bool get accountUnavailable => error is StatisticsAccountUnavailable;
  bool loading = false;
  RefreshRequestCoordinator _loads = RefreshRequestCoordinator();
  Object? _loadKey;
  num? _lastKnownTotal;
  ControllerRecordStatistics({
    this.auth,
    this.offline,
    required this.accountId,
    required this.kind,
    this.currency,
    this._history = false,
    this.requestTimeout = const Duration(seconds: 30),
    ServiceRecordStatistics? service,
  }) : assert((auth == null) != (offline == null)),
       service = service ?? ServiceRecordStatistics(),
       _owner = offline?.profile.account ?? auth?.currentAccount,
       _observedAccount = offline?.profile.account ?? auth?.currentAccount,
       _storage = auth?.preferredStorage ?? DataStorageLocation.local,
       _personalDataRevision = auth?.personalDataRevision ?? 0 {
    auth?.addListener(_authChanged);
    offline?.access.addListener(_authChanged);
  }

  bool Function() captureViewScope() {
    final account = _currentAccount;
    final storage = _currentStorage;
    final revision = _currentRevision;
    return () =>
        !notifierDisposed &&
        account != null &&
        account.isNotEmpty &&
        account == _owner &&
        account == _currentAccount &&
        storage == _currentStorage &&
        revision == _currentRevision &&
        (offline?.profile.validAt(DateTime.now()) ?? true);
  }

  void _authChanged() {
    if (notifierDisposed) return;
    final account = _currentAccount;
    if (_observedAccount != account ||
        _storage != _currentStorage ||
        _personalDataRevision != _currentRevision) {
      _request++;
      _observedAccount = account;
      _loads = RefreshRequestCoordinator();
      _loadKey = null;
      _lastKnownTotal = null;
      data = null;
      error = null;
      loading = false;
      _storage = _currentStorage;
      _personalDataRevision = _currentRevision;
      notifyListeners();
      if (_owner == _currentAccount) unawaited(load());
    }
  }

  Future<void> retry() => load(force: true, knownTotal: _lastKnownTotal);

  Future<void> load({bool force = false, num? knownTotal}) {
    if (notifierDisposed ||
        accountId.isEmpty ||
        _owner == null ||
        _owner.isEmpty ||
        _owner != _currentAccount) {
      return Future<void>.value();
    }
    final now = DateTime.now();
    // A changed summary total can signal a newer write. Keep it in the
    // request identity, but use the aggregate response for the displayed total.
    _lastKnownTotal = !_history && _currentStorage == DataStorageLocation.cloud
        ? knownTotal
        : null;
    final key = (
      _currentStorage,
      _currentRevision,
      DateTime(now.year, now.month, now.day),
      _lastKnownTotal,
    );
    if (_loadKey != key) {
      _request++;
      _loads = RefreshRequestCoordinator();
      _loadKey = key;
    }
    final loads = _loads;
    if (force && loads.isRunning) _request++;
    return loads.run(() {
      if (notifierDisposed || !identical(loads, _loads)) {
        return Future<void>.value();
      }
      return _load(now);
    }, force: force);
  }

  Future<void> _load(DateTime now) async {
    if (notifierDisposed ||
        accountId.isEmpty ||
        _owner == null ||
        _owner.isEmpty ||
        _owner != _currentAccount) {
      return;
    }
    final request = ++_request;
    final storage = _currentStorage;
    loading = true;
    error = null;
    notifyListeners();
    if (!_isCurrentRequest(request, storage)) {
      return;
    }
    var reading = true;
    try {
      if (offline case final local?) {
        final result = await local
            .read(
              accountId: accountId,
              kind: kind,
              now: now,
              history: _history,
              currency: currency,
              shouldContinue: () =>
                  reading && _isCurrentRequest(request, storage),
            )
            .timeout(requestTimeout);
        if (_isCurrentRequest(request, storage)) data = result;
        return;
      }
      final useLedgerBuckets = _history || storage == DataStorageLocation.cloud;
      final totalFuture = useLedgerBuckets
          ? Future<num?>.value(null)
          : Future<num>.sync(
              () => service.readTotal(
                owner: _owner,
                storage: storage,
                accountId: accountId,
                kind: kind,
                currency: currency,
              ),
            );
      // Observe both requests immediately and fail fast. Future.wait still
      // consumes late errors; finally closes pagination without waiting for
      // the unrelated request to complete or time out.
      final results = await Future.wait<Object?>([
        Future<List<Map<String, dynamic>>>.sync(
          () => service.read(
            owner: _owner,
            storage: storage,
            accountId: accountId,
            kind: kind,
            currency: currency,
            now: now,
            history: useLedgerBuckets,
            shouldContinue: () =>
                reading && _isCurrentRequest(request, storage),
          ),
        ),
        totalFuture,
      ], eagerError: true).timeout(requestTimeout);
      if (!_isCurrentRequest(request, storage)) {
        return;
      }
      data = ModelRecordStatistics.fromRows(
        results[0] as List<Map<String, dynamic>>,
        now: now,
        totalOverride: results[1] as num?,
      );
    } catch (failure) {
      if (_isCurrentRequest(request, storage)) {
        error = failure;
        // History remains usable during a same-scope refresh. A scope change
        // still clears it in _authChanged before reading the new source.
        if (!_history || accountUnavailable) data = null;
      }
    } finally {
      // A timed-out Future leaves its HTTP work alive; prevent it from
      // requesting another page when the in-flight response eventually returns.
      reading = false;
      if (_isCurrentRequest(request, storage)) {
        loading = false;
        notifyListeners();
      }
    }
  }

  bool _isCurrentRequest(int request, DataStorageLocation storage) =>
      !notifierDisposed &&
      request == _request &&
      _owner == _currentAccount &&
      storage == _currentStorage &&
      _personalDataRevision == _currentRevision;

  @override
  void dispose() {
    _request++;
    auth?.removeListener(_authChanged);
    offline?.access.removeListener(_authChanged);
    super.dispose();
  }
}
