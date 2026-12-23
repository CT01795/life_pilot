import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Reads a gallery selection without mutating or saving an obsolete draft.
class EventCoverPicker {
  EventCoverPicker({Future<XFile?> Function()? pick, this.verifyImage = false})
    : _pick = pick ?? _pickImage;

  final Future<XFile?> Function() _pick;
  final bool verifyImage;
  bool _picking = false;

  static Future<XFile?> _pickImage() => ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 82,
  );

  Future<void> open(
    BuildContext context, {
    required bool Function() isCurrent,
    required ValueChanged<String> onSelected,
  }) async {
    if (_picking || !context.mounted) return;
    final route = ModalRoute.of(context);
    final scope = WidgetsRouteScope.maybeOf(context);
    bool current() =>
        context.mounted &&
        route?.isCurrent != false &&
        scope?.isCurrent() != false &&
        isCurrent();
    if (!current()) return;
    _picking = true;
    try {
      final image = await _pick();
      if (image == null || !current()) return;
      final bytes = await image.readAsBytes();
      if (!current()) return;
      if (verifyImage) {
        // Decode a tiny preview before replacing the previous draft photo.
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
        try {
          final frame = await codec.getNextFrame();
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      }
      if (current()) onSelected(base64Encode(bytes));
    } catch (_) {
      if (context.mounted && current()) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
        );
      }
    } finally {
      _picking = false;
    }
  }
}
