import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/utils/record_categories.dart';

enum HomeQuickAccountStatus { found, missing, unavailable, obsolete }

/// Owns the active quick-entry flow for a home, independent of its buttons.
final class ControllerHomeQuickEntry {
  bool _running = false;
  final _selections = <bool, Object>{};
  final _revisions = <bool, int>{};

  bool switchingLedger({required bool points}) =>
      _selections.containsKey(points);
  int selectionRevision({required bool points}) => _revisions[points] ?? 0;

  void resetSelections() {
    _selections.clear();
    for (final points in [false, true]) {
      _revisions[points] = selectionRevision(points: points) + 1;
    }
  }

  Future<void> runSelection({
    required bool points,
    required void Function() onChanged,
    required Future<void> Function() save,
  }) async {
    if (switchingLedger(points: points)) return;
    final token = _selections[points] = Object();
    _revisions[points] = selectionRevision(points: points) + 1;
    try {
      onChanged();
      await save();
    } finally {
      if (identical(_selections[points], token)) {
        _selections.remove(points);
        onChanged();
      }
    }
  }

  Future<void> runForLedger({
    required bool points,
    required Future<void> Function() open,
  }) => switchingLedger(points: points) ? Future<void>.value() : _run(open);

  bool Function() captureLedgerAction<T>({
    required bool points,
    required T Function() readTarget,
    required bool Function() isSessionCurrent,
  }) => captureSelection(
    readSelection: () => (readTarget(), selectionRevision(points: points)),
    isSessionCurrent: () =>
        isSessionCurrent() && !switchingLedger(points: points),
  );

  /// Capture selection identity, not the version of its displayed summary.
  static bool Function() captureSelection<T>({
    required T Function() readSelection,
    required bool Function() isSessionCurrent,
  }) {
    final selection = readSelection();
    return () => isSessionCurrent() && selection == readSelection();
  }

  static Future<({HomeQuickAccountStatus status, T? account})> readAccount<T>({
    required bool Function() isCurrent,
    required Future<T?> Function() read,
  }) async {
    if (!isCurrent()) {
      return (status: HomeQuickAccountStatus.obsolete, account: null);
    }
    try {
      final account = await read();
      if (!isCurrent()) {
        return (status: HomeQuickAccountStatus.obsolete, account: null);
      }
      return (
        status: account == null
            ? HomeQuickAccountStatus.missing
            : HomeQuickAccountStatus.found,
        account: account,
      );
    } catch (_) {
      return (
        status: isCurrent()
            ? HomeQuickAccountStatus.unavailable
            : HomeQuickAccountStatus.obsolete,
        account: null,
      );
    }
  }

  /// A missing prefill is optional; an obsolete destination is not.
  Future<({(bool, String) draft, bool unavailable})?> resolveDefaults({
    required bool points,
    required bool Function() isCurrent,
    required Future<(bool, String)?> Function() read,
  }) async {
    if (!isCurrent()) return null;
    final fallback = (points, RecordCategories.uncategorized);
    try {
      final defaults = await read();
      return isCurrent()
          ? (draft: defaults ?? fallback, unavailable: false)
          : null;
    } on ManualEntryDefaultsScopeChanged {
      return null;
    } catch (_) {
      return isCurrent() ? (draft: fallback, unavailable: true) : null;
    }
  }

  Future<void> _run(Future<void> Function() open) async {
    if (_running) return;
    _running = true;
    try {
      await open();
    } finally {
      _running = false;
    }
  }
}
