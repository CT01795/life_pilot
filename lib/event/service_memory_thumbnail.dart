import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:life_pilot/utils/service/service_image_thumbnail.dart';

class ServiceMemoryThumbnail {
  static const field = 'thumbnail_base64';

  static String fingerprint(String source) =>
      sha256.convert(utf8.encode(source)).toString();

  static Future<String?> encode(String? source) async {
    if (source == null ||
        source.isEmpty ||
        source.startsWith('http://') ||
        source.startsWith('https://') ||
        source.length > 16 * 1024 * 1024) {
      return null;
    }
    try {
      final payload = source.startsWith('data:') && source.contains(',')
          ? source.substring(source.indexOf(',') + 1)
          : source;
      return await encodeImageThumbnail(base64Decode(payload));
    } catch (_) {
      // Generating a display derivative must not block saving the original.
      return null;
    }
  }
}
