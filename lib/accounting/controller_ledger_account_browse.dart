import 'package:flutter/foundation.dart';

/// Separates a successful account write from permission to move the list.
final class ControllerLedgerAccountBrowse extends ChangeNotifier {
  int _revision = 0;

  void changed() {
    _revision++;
    notifyListeners();
  }

  bool Function() capture() {
    final revision = _revision;
    return () => _revision == revision;
  }
}
