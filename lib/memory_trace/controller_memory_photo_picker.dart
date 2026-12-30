import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/event/service_event_cover_file.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

/// Owns a single gallery → preview → confirmation operation. It never saves
/// the memory, and rechecks both the draft scope and its source route.
class ControllerMemoryPhotoPicker extends SafeChangeNotifier {
  ControllerMemoryPhotoPicker({
    Future<XFile?> Function()? pick,
    Future<void> Function(Uint8List)? verify,
  }) : _pick = pick ?? pickEventCoverFile,
       _verify = verify ?? verifyEventCoverBytes;

  final Future<XFile?> Function() _pick;
  final Future<void> Function(Uint8List) _verify;
  bool _opening = false;
  bool get opening => _opening;

  Future<void> choose({
    required bool Function() isCurrent,
    required bool Function() sourceVisible,
    required Future<bool?> Function(ControllerMemoryPhotoPreview) confirm,
    required void Function(String) onConfirmed,
    required void Function() onGalleryFailure,
  }) async {
    bool current() => !notifierDisposed && isCurrent();
    if (_opening || !current() || !sourceVisible()) return;
    _opening = true;
    notifyListeners();
    try {
      final XFile? file;
      try {
        file = await _pick();
      } catch (_) {
        if (current() && sourceVisible()) onGalleryFailure();
        return;
      }
      if (file == null || !current() || !sourceVisible()) return;
      final preview = ControllerMemoryPhotoPreview._(file, _verify, current);
      try {
        unawaited(preview.read());
        final accepted = await confirm(preview);
        final bytes = preview.bytes;
        if (accepted == true && bytes != null && current() && sourceVisible()) {
          onConfirmed(base64Encode(bytes));
        }
      } finally {
        preview.dispose();
      }
    } finally {
      _opening = false;
      notifyListeners();
    }
  }
}

/// Holds only this gallery selection, so a failed read never reopens the
/// gallery and cannot replace the original draft photo.
class ControllerMemoryPhotoPreview extends SafeChangeNotifier {
  ControllerMemoryPhotoPreview._(this._file, this._verify, this._isCurrent);

  final XFile _file;
  final Future<void> Function(Uint8List) _verify;
  final bool Function() _isCurrent;
  Uint8List? _bytes;
  bool _loading = false;

  Uint8List? get bytes => _bytes;
  bool get loading => _loading;

  Future<void> read() async {
    bool current() => !notifierDisposed && _isCurrent();
    if (_loading || !current()) return;
    _bytes = null;
    _loading = true;
    notifyListeners();
    try {
      final bytes = await _file.readAsBytes();
      if (!current()) return;
      await _verify(bytes);
      if (current()) _bytes = bytes;
    } catch (_) {
      // A null result after loading is shown as a retryable read failure.
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
