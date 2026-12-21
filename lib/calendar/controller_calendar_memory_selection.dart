import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef CalendarMemorySource = ({
  Future<Set<String>> Function(Set<String>) read,
  String Function(EventItem) idForEvent,
  bool Function() isCurrent,
});

/// Scoped to a single day dialog. A checked row represents a saved memory,
/// not an optimistic selection or a command to delete that memory.
class ControllerCalendarMemorySelection extends SafeChangeNotifier {
  ControllerCalendarMemorySelection.forDay(
    this._read, {
    required Listenable changes,
    required Iterable<EventItem> Function() events,
    required bool Function() isCurrent,
    String Function(EventItem)? memoryIdForEvent,
  }) {
    _isCurrent = isCurrent;
    void sync() {
      if (!isCurrent() || notifierDisposed) return;
      unawaited(
        _load({
          for (final event in events())
            if (!event.isHoliday) memoryIdForEvent?.call(event) ?? event.id,
        }),
      );
    }

    changes.addListener(sync);
    _unbind = () => changes.removeListener(sync);
    sync();
  }

  final Future<Set<String>> Function(Set<String>) _read;
  VoidCallback? _unbind;
  bool Function()? _isCurrent;
  bool get _active => !notifierDisposed && _isCurrent?.call() != false;
  final _added = <String>{};
  final _unchecked = <String>{};
  final _saving = <String>{};
  final _loaded = <String>{};
  final _reading = <String>{};

  bool added(String id) => _added.contains(id) && !_unchecked.contains(id);
  bool busy(String id) => _reading.contains(id) || _saving.contains(id);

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
    if (!_active || busy(id) || !added(id)) return;
    _unchecked.add(id);
    notifyListeners();
  }

  Future<void> _load(Set<String> ids) async {
    if (!_active) return;
    final missing = ids.difference(_loaded).difference(_reading);
    if (missing.isEmpty) return;
    _reading.addAll(missing);
    notifyListeners();
    try {
      final found = await _read(missing);
      if (!_active) return;
      // An absence in a stale lookup cannot undo a successful write.
      _added.addAll(found.intersection(missing));
      _loaded.addAll(missing);
    } catch (error, stackTrace) {
      // A failed batch is not proof of absence. The write flow rechecks
      // the individual memory before asking for confirmation.
      logger.w(
        'Calendar memory lookup failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (!notifierDisposed) {
        _reading.removeAll(missing);
        notifyListeners();
      }
    }
  }

  Future<void> _add(String id, Future<bool> Function() save) async {
    if (!_active || added(id) || busy(id)) return;
    _saving.add(id);
    notifyListeners();
    try {
      if (await save() && _active) {
        _loaded.add(id);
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

  @override
  void dispose() {
    _unbind?.call();
    _unbind = null;
    super.dispose();
  }
}
