import 'package:life_pilot/utils/safe_change_notifier.dart';

/// Coordinates editor readiness without retaining a platform view or Widget.
class ModelBlocklyMessageQueue extends SafeChangeNotifier {
  void Function(Map<String, dynamic>)? _send;
  bool _ready = false;
  bool _requested = false;
  bool _awaitingResponse = false;
  int _nextRequestId = 0;
  int? _pendingRequestId;
  int? _maxBlocks;
  bool get isReady => _ready && !notifierDisposed;

  void attach(void Function(Map<String, dynamic>) send) {
    if (notifierDisposed) return;
    final wasReady = _ready;
    _send = send;
    _ready = false;
    _requested = _requested || _awaitingResponse;
    _awaitingResponse = false;
    _pendingRequestId = null;
    if (wasReady) notifyListeners();
  }

  void markReady() {
    if (notifierDisposed || _send == null || _ready) return;
    _ready = true;
    _sendMaxBlocks();
    if (_requested) requestCommands();
    notifyListeners();
  }

  void setMaxBlocks(int value) {
    if (notifierDisposed) return;
    _maxBlocks = value;
    _sendMaxBlocks();
  }

  void _sendMaxBlocks() {
    if (!_ready || _maxBlocks == null) return;
    _send?.call({'type': 'set_max_blocks', 'maxBlocks': _maxBlocks});
  }

  void requestCommands() {
    if (notifierDisposed || _awaitingResponse) return;
    if (!_ready) {
      _requested = true;
      return;
    }
    _requested = false;
    _awaitingResponse = true;
    _pendingRequestId = ++_nextRequestId;
    _send?.call({'type': 'request_commands', 'requestId': _pendingRequestId});
  }

  bool acceptsResponse(Object? requestId) =>
      !notifierDisposed && _awaitingResponse && requestId == _pendingRequestId;

  bool completeRequest(Object? requestId) {
    if (!acceptsResponse(requestId)) return false;
    _awaitingResponse = false;
    _pendingRequestId = null;
    return true;
  }

  void cancelRequest() {
    _requested = false;
    _awaitingResponse = false;
    _pendingRequestId = null;
  }

  void clearDraft() {
    if (!isReady || _awaitingResponse) return;
    _send?.call({'type': 'clear_workspace'});
  }

  @override
  void dispose() {
    if (notifierDisposed) return;
    _send = null;
    _ready = false;
    cancelRequest();
    super.dispose();
  }
}
