import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:life_pilot/accounting/model_account_thumbnail.dart';

Future<String?> encodeImageThumbnail(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final landscape = descriptor.width >= descriptor.height;
      final longest = landscape ? descriptor.width : descriptor.height;
      final edge = longest < ModelAccountThumbnail.edge
          ? longest
          : ModelAccountThumbnail.edge;
      final codec = await descriptor.instantiateCodec(
        targetWidth: landscape ? edge : null,
        targetHeight: landscape ? null : edge,
      );
      try {
        final frame = await codec.getNextFrame();
        try {
          final png = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (png != null &&
              png.lengthInBytes <= ModelAccountThumbnail.maxBytes) {
            return base64Encode(
              png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
            );
          }
          final raw = await frame.image.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          );
          if (raw == null) return null;
          return await compute(ModelAccountThumbnail.encode, (
            rgba: raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
            width: frame.image.width,
            height: frame.image.height,
          ));
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}
