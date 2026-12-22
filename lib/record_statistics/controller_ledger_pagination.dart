import 'package:flutter/foundation.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef _LedgerPageReader<T> =
    Future<LedgerExplorerPage<T>> Function(int offset);

Future<LedgerExplorerPage<T>?> readLedgerAccountRefreshWindow<T>({
  required Future<List<T>> Function(int offset, int limit) read,
  required int pageSize,
  required int keepRows,
  required bool Function() isCurrent,
}) => readLedgerRefreshWindow(
  keepRows: keepRows,
  isCurrent: isCurrent,
  reader: (offset) async {
    final rows = await read(offset, pageSize + 1);
    return LedgerExplorerPage<T>(
      rows: rows.take(pageSize).toList(growable: false),
      nextOffset: rows.length > pageSize ? offset + pageSize : null,
    );
  },
);

/// Rebuild a visible window without publishing a partial refresh.
/// Full-filter totals always come from the first page.
Future<LedgerExplorerPage<T>?> readLedgerRefreshWindow<T>({
  required Future<LedgerExplorerPage<T>> Function(int offset) reader,
  required int keepRows,
  required bool Function() isCurrent,
}) async {
  if (!isCurrent()) return null;
  final first = await reader(0);
  if (!isCurrent()) return null;
  var nextOffset = first.nextOffset;
  final rows = <T>[...first.rows];
  var lastOffset = 0;
  while (rows.length < keepRows &&
      nextOffset != null &&
      nextOffset > lastOffset) {
    lastOffset = nextOffset;
    final more = await reader(lastOffset);
    if (!isCurrent()) return null;
    rows.addAll(more.rows);
    nextOffset = more.nextOffset;
  }
  return LedgerExplorerPage<T>(
    rows: List.unmodifiable(rows),
    nextOffset: nextOffset != null && nextOffset > lastOffset
        ? nextOffset
        : null,
    totals: first.totals,
    accountTotal: first.accountTotal,
    latest: first.latest,
  );
}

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
  _LedgerPageReader<T>? _reader;
  Future<void>? _append;
  Object? _scope;
  Object _revision = Object();
  Object _viewportRevision = Object();
  Object get viewportRevision => _viewportRevision;
  ({Object viewport, bool requestedMore}) get navigationState =>
      (viewport: _viewportRevision, requestedMore: _requestedMore);
  LedgerExplorerPage<T>? page;
  bool loading = false;
  bool _loadingMore = false;
  Object? error;
  Object? appendError;
  bool _requestedMore = false;
  int _refreshWindow = 0;

  LedgerAccountFooter get accountFooter => LedgerAccountFooter.fromPage(
    hasRows: page?.rows.isNotEmpty == true,
    readingFirstPage: loading || error != null,
    hasMore: page?.nextOffset != null,
    requestedMore: _requestedMore,
    readingMore: _loadingMore,
    appendFailed: appendError != null,
  );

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

  /// Publish a write that doesn't change membership or ordering. A read in
  /// flight may have captured old values, so replace it with a fresh window.
  Future<void> reconcileVisibleRows(T Function(T) patch) async {
    if (notifierDisposed || !canRead() || _patchVisibleRows(patch)) return;
    final reader = _reader;
    final scope = _scope;
    if (reader == null) return;
    await start(reader, scope: scope);
    if (!notifierDisposed && canRead() && scope == _scope) {
      if (error case final Object failure) throw failure;
    }
  }

  bool _patchVisibleRows(T Function(T) patch) {
    final previous = page;
    if (notifierDisposed ||
        !canRead() ||
        loading ||
        _loadingMore ||
        error != null ||
        previous == null) {
      return false;
    }
    page = LedgerExplorerPage<T>(
      rows: List.unmodifiable(previous.rows.map(patch)),
      nextOffset: previous.nextOffset,
      totals: previous.totals,
      accountTotal: previous.accountTotal,
      latest: previous.latest,
    );
    notifyListeners();
    return true;
  }

  void _replace(_LedgerPageReader<T>? reader, {Object? scope}) {
    if (scope == null || scope != _scope) _viewportRevision = Object();
    _revision = Object();
    _scope = scope;
    _append = null;
    _reader = reader;
    page = null;
    loading = _loadingMore = false;
    error = appendError = null;
    _requestedMore = false;
    _refreshWindow = 0;
  }

  /// Apply a committed write to the visible snapshot before starting a new
  /// read. The new revision rejects any older first-page or append response.
  Future<bool> refreshAfterWrite(
    T? Function(T) patch, {
    int Function(T, T)? order,
  }) async {
    final reader = _reader;
    if (reader == null || notifierDisposed || !canRead()) return true;
    final refresh = start(
      reader,
      scope: _scope,
      patchRetained: patch,
      orderRetained: order,
    );
    final ticket = _revision;
    await refresh;
    return !_current(ticket) || error == null;
  }

  Future<void> start(
    Future<LedgerExplorerPage<T>> Function(int offset) reader, {
    Object? scope,
    LedgerExplorerPage<T>? restored,
    ({Object viewport, bool requestedMore})? restoredNavigation,
    T? Function(T)? patchRetained,
    int Function(T, T)? orderRetained,
  }) async {
    if (notifierDisposed || !canRead()) return;
    final retained = scope != null && scope == _scope ? page : null;
    final requestedMore = retained != null && _requestedMore;
    final keepRows = retained == null
        ? 0
        : _refreshWindow > retained.rows.length
        ? _refreshWindow
        : retained.rows.length;
    _replace(reader, scope: scope);
    if (restored != null) {
      page = restored;
      if (restoredNavigation != null) {
        _viewportRevision = restoredNavigation.viewport;
        _requestedMore = restoredNavigation.requestedMore;
      }
      notifyListeners();
      return;
    }
    page = retained == null || patchRetained == null
        ? retained
        : LedgerExplorerPage<T>(
            rows: List.unmodifiable(
              _patchRows(retained.rows, patchRetained, orderRetained),
            ),
            nextOffset: retained.nextOffset,
            totals: retained.totals,
            accountTotal: retained.accountTotal,
            latest: retained.latest,
          );
    _requestedMore = requestedMore;
    _refreshWindow = keepRows;
    final ticket = _revision;
    loading = true;
    notifyListeners();
    if (!_current(ticket)) return;
    try {
      final result = await readLedgerRefreshWindow(
        reader: reader,
        keepRows: keepRows,
        isCurrent: () => _current(ticket),
      );
      if (result != null && _current(ticket)) {
        page = result;
        _refreshWindow = 0;
      }
    } catch (failure) {
      if (_current(ticket)) error = failure;
    } finally {
      if (_current(ticket)) {
        loading = false;
        notifyListeners();
      }
    }
  }

  List<T> _patchRows(
    List<T> rows,
    T? Function(T) patch,
    int Function(T, T)? order,
  ) {
    final updated = <T>[];
    for (final row in rows) {
      if (patch(row) case final T next) updated.add(next);
    }
    if (order != null) updated.sort(order);
    return updated;
  }

  /// Retry the same reader/filter, not the text currently in the search box.
  Future<void> retry() {
    final reader = _reader;
    if (reader == null || loading || error == null) return Future.value();
    return start(reader, scope: _scope);
  }

  Future<void> loadMore() {
    if (notifierDisposed || !canRead()) return Future.value();
    if (_append != null) return _append!;
    final reader = _reader;
    final before = page;
    final offset = before?.nextOffset;
    if (reader == null ||
        before == null ||
        offset == null ||
        loading ||
        error != null) {
      return Future.value();
    }
    final ticket = _revision;
    _loadingMore = true;
    _requestedMore = true;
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
        _loadingMore = false;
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
