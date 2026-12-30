import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

Future<XFile?> pickEventCoverFile() => ImagePicker().pickImage(
  source: ImageSource.gallery,
  maxWidth: 1600,
  imageQuality: 82,
);

Future<void> verifyEventCoverBytes(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
  try {
    final frame = await codec.getNextFrame();
    frame.image.dispose();
  } finally {
    codec.dispose();
  }
}
