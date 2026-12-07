import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

/// Scoped to a single day dialog. A checked row represents a saved memory,
/// not an optimistic selection or a command to delete that memory.
class ControllerCalendarMemorySelection extends SafeChangeNotifier {
  ControllerCalendarMemorySelection(this._read);

  final Future<Set<String>> Function(Set<String>) _read;
  final _added = <String>{};
  final _unchecked = <String>{};
  final _saving = <String>{};
  final _lastSaved = <String, int>{};
  int _saveRevision = 0;
  int _revision = 0;
  bool _loading = false;

  bool added(String id) => _added.contains(id) && !_unchecked.contains(id);
  bool busy(String id) => _loading || _saving.contains(id);

  Future<void> setSelected(
    String id,
    bool selected,
    Future<bool> Function() save,
  ) async {
    if (selected) {
      await _add(id, save);
    } else {
      _uncheck(id);
    }
  }

  /// Allow an explicit replacement in this dialog without deleting the saved
  /// memory. A newly opened dialog will read the persisted status again.
  void _uncheck(String id) {
    if (notifierDisposed || busy(id) || !added(id)) return;
    _unchecked.add(id);
    notifyListeners();
  }

  Future<void> load(Set<String> ids) async {
    if (notifierDisposed) return;
    final revision = ++_revision;
    final writesAtStart = _saveRevision;
    _loading = true;
    try {
      final found = await _read(ids);
      if (notifierDisposed || revision != _revision) return;
      _added
        ..clear()
        ..addAll(found)
        ..addAll([
          for (final entry in _lastSaved.entries)
            if (entry.value > writesAtStart && ids.contains(entry.key))
              entry.key,
        ]);
    } catch (error, stackTrace) {
      // A failed batch is not proof of absence. The write flow rechecks
      // the individual memory before asking for confirmation.
      logger.w(
        'Calendar memory lookup failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (!notifierDisposed && revision == _revision) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _add(String id, Future<bool> Function() save) async {
    if (notifierDisposed || added(id) || busy(id)) return;
    _saving.add(id);
    notifyListeners();
    try {
      if (await save() && !notifierDisposed) {
        _lastSaved[id] = ++_saveRevision;
        _added.add(id);
        _unchecked.remove(id);
      }
    } finally {
      if (!notifierDisposed) {
        _saving.remove(id);
        notifyListeners();
      }
    }
  }
}
