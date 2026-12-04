import 'package:flutter/foundation.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef LedgerPageReader<T> =
    Future<LedgerExplorerPage<T>> Function(int offset);

/// Account-scoped list state. Both cloud and device readers can return the
/// same page model; the reader determines how to calculate complete totals.
class ControllerLedgerPagination<T> extends SafeChangeNotifier {
  ControllerLedgerPagination({
    required this.canRead,
    required this.accessChanges,
  }) {
    accessChanges.addListener(_onAccessChanged);
  }

  final bool Function() canRead;
  final Listenable accessChanges;
  LedgerPageReader<T>? _reader;
  Future<void>? _append;
  Object _revision = Object();
  Object get revision => _revision;
  LedgerExplorerPage<T>? page;
  bool loading = false;
  bool loadingMore = false;
  Object? error;
  Object? appendError;

  bool _current(Object ticket) =>
      !notifierDisposed && canRead() && identical(ticket, _revision);

  void _onAccessChanged() {
    if (!canRead()) clear();
  }

  void clear() {
    if (notifierDisposed) return;
    _replace(null);
    notifyListeners();
  }

  void _replace(LedgerPageReader<T>? reader) {
    _revision = Object();
    _append = null;
    _reader = reader;
    page = null;
    loading = loadingMore = false;
    error = appendError = null;
  }

  Future<void> start(
    LedgerPageReader<T> reader, {
    LedgerExplorerPage<T>? restored,
  }) async {
    if (notifierDisposed || !canRead()) return;
    _replace(reader);
    if (restored != null) {
      page = restored;
      notifyListeners();
      return;
    }
    final ticket = _revision;
    loading = true;
    notifyListeners();
    if (!_current(ticket)) return;
    try {
      final result = await reader(0);
      if (_current(ticket)) page = result;
    } catch (failure) {
      if (_current(ticket)) error = failure;
    } finally {
      if (_current(ticket)) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() {
    if (notifierDisposed || !canRead()) return Future.value();
    if (_append != null) return _append!;
    final reader = _reader;
    final before = page;
    final offset = before?.nextOffset;
    if (reader == null || before == null || offset == null || loading) {
      return Future.value();
    }
    final ticket = _revision;
    loadingMore = true;
    appendError = null;
    Future<void> read() async {
      try {
        final result = await reader(offset);
        if (!_current(ticket)) return;
        page = LedgerExplorerPage<T>(
          rows: List.unmodifiable([...before.rows, ...result.rows]),
          nextOffset: result.nextOffset,
          totals: before.totals,
          accountTotal: before.accountTotal,
          latest: before.latest,
        );
      } catch (failure) {
        if (_current(ticket)) appendError = failure;
      }
    }

    final request = _append = read().whenComplete(() {
      if (_current(ticket)) {
        _append = null;
        loadingMore = false;
        notifyListeners();
      }
    });
    notifyListeners();
    return request;
  }

  @override
  void dispose() {
    accessChanges.removeListener(_onAccessChanged);
    super.dispose();
  }
}
