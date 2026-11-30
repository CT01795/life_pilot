import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;

/// Original names identify attachments uploaded with a matching thumbnail.
/// Earlier attachments have no thumbnail and remain readable on demand.
class ModelFeedbackThumbnail {
  static const originalSuffix = '.original.png';

  static String? pathFor(String path) => path.endsWith(originalSuffix)
      ? '${path.substring(0, path.length - originalSuffix.length)}.thumb.png'
      : null;

  static Future<Uint8List?> encode(Uint8List bytes) => compute(_encode, bytes);

  static Uint8List? _encode(Uint8List bytes) {
    final original = image.decodeImage(bytes);
    if (original == null) return null;
    const maxEdge = 320;
    final width = original.width;
    final height = original.height;
    final thumbnail = width <= maxEdge && height <= maxEdge
        ? original
        : image.copyResize(
            original,
            width: width >= height ? maxEdge : null,
            height: height > width ? maxEdge : null,
            interpolation: image.Interpolation.average,
          );
    return image.encodePng(thumbnail);
  }
}
