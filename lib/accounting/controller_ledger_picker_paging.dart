import 'dart:async';

import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef LedgerPickerPage<T, C> = ({List<T> rows, C? next});
typedef LedgerPickerReader<T, C> = Future<LedgerPickerPage<T, C>> Function(C?);

/// One query at a time, with independent first-page and continuation errors.
class ControllerLedgerPickerPaging<T, C extends Object>
    extends SafeChangeNotifier {
  ControllerLedgerPickerPaging({
    required this.isCurrent,
    required this.keyOf,
    required LedgerPickerReader<T, C> read,
    LedgerPickerPage<T, C>? initial,
    Object? initialError,
  }) : _reader = read,
       _rows = List.unmodifiable(initial?.rows ?? <T>[]),
       _next = initial?.next,
       _firstError = initialError;

  final bool Function() isCurrent;
  final Object Function(T) keyOf;
  LedgerPickerReader<T, C> _reader;
  List<T> _rows;
  C? _next;
  Timer? _debounce;
  int _revision = 0;
  bool _reading = false;
  Object? _firstError, _moreError;

  int get revision => _revision;
  List<T> get rows => _rows;
  bool get loading => _reading || _debounce?.isActive == true;
  bool get hasMore => _next != null;
  Object? get firstError => _firstError;
  Object? get moreError => _moreError;

  bool _active(int revision) =>
      !notifierDisposed && revision == _revision && isCurrent();

  void changeQuery(LedgerPickerReader<T, C> read, {Duration? debounce}) {
    if (notifierDisposed || !isCurrent()) return;
    _debounce?.cancel();
    final revision = ++_revision;
    _reader = read;
    _rows = const [];
    _next = null;
    _reading = false;
    _firstError = _moreError = null;
    if (debounce == null) {
      unawaited(retryFirst());
    } else {
      _debounce = Timer(debounce, () {
        if (!_active(revision)) return;
        _debounce = null;
        unawaited(retryFirst());
      });
      notifyListeners();
    }
  }

  Future<void> retryFirst() => _read(append: false);
  Future<void> loadMore() => _read(append: true);

  Future<void> _read({required bool append}) async {
    final revision = _revision;
    final cursor = append ? _next : null;
    if (!_active(revision) || loading || (append && cursor == null)) return;
    _reading = true;
    if (append) {
      _moreError = null;
    } else {
      _firstError = null;
    }
    notifyListeners();
    try {
      if (!_active(revision)) return;
      final result = await _reader(cursor);
      if (!_active(revision)) return;
      final seen = {if (append) ..._rows.map(keyOf)};
      _rows = List.unmodifiable([
        if (append) ..._rows,
        ...result.rows.where((row) => seen.add(keyOf(row))),
      ]);
      _next = result.next;
    } catch (error) {
      if (!_active(revision)) return;
      if (append) {
        _moreError = error;
      } else {
        _firstError = error;
      }
    } finally {
      if (_active(revision)) {
        _reading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
