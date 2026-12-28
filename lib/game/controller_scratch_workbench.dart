import 'dart:async';

import 'package:life_pilot/game/model_blockly_message_queue.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

enum ScratchRunStatus { idle, preparing, running, failed }

/// Coordinates the bridge and one run; the game controller still owns moves,
/// obstacle/finish events and scoring.
class ControllerScratchWorkbench<T> extends SafeChangeNotifier {
  ControllerScratchWorkbench({
    required this._execute,
    this.responseTimeout = const Duration(seconds: 10),
  }) {
    messages.addListener(notifyListeners);
  }

  final Future<void> Function(List<T>) _execute;
  final Duration responseTimeout;
  final messages = ModelBlocklyMessageQueue();
  Timer? _deadline;
  bool Function()? _isCurrent;
  ScratchRunStatus _status = ScratchRunStatus.idle;
  bool _editorVisible = true;

  ScratchRunStatus get status => _status;
  bool get editorVisible => _editorVisible;
  bool get busy =>
      _status == ScratchRunStatus.preparing ||
      _status == ScratchRunStatus.running;
  bool get canClear => !notifierDisposed && !busy && messages.isReady;

  void toggleEditor() {
    if (notifierDisposed) return;
    _editorVisible = !_editorVisible;
    notifyListeners();
  }

  void tryRun({required bool Function() isCurrent}) {
    if (notifierDisposed || busy || !isCurrent()) return;
    _isCurrent = isCurrent;
    _status = ScratchRunStatus.preparing;
    _deadline = Timer(responseTimeout, () {
      messages.cancelRequest();
      _status = ScratchRunStatus.failed;
      _isCurrent = null;
      notifyListeners();
    });
    messages.requestCommands();
    notifyListeners();
  }

  Future<void> acceptCommands(List<T> commands) async {
    if (notifierDisposed || _status != ScratchRunStatus.preparing) return;
    _deadline?.cancel();
    final isCurrent = _isCurrent;
    if (isCurrent?.call() != true) {
      _status = ScratchRunStatus.idle;
      _isCurrent = null;
      notifyListeners();
      return;
    }
    _status = ScratchRunStatus.running;
    notifyListeners();
    try {
      if (!notifierDisposed && isCurrent?.call() == true) {
        await _execute(List<T>.of(commands));
      }
      _status = ScratchRunStatus.idle;
    } catch (_) {
      _status = ScratchRunStatus.failed;
    } finally {
      _isCurrent = null;
      notifyListeners();
    }
  }

  void clearDraft({required bool Function() isCurrent}) {
    if (canClear && isCurrent()) messages.clearDraft();
  }

  @override
  void dispose() {
    _deadline?.cancel();
    _isCurrent = null;
    messages.removeListener(notifyListeners);
    messages.dispose();
    super.dispose();
  }
}
