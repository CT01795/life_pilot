import 'dart:async';
import 'dart:typed_data';

import 'package:life_pilot/family_handbook/family_password_derivation_native.dart'
    if (dart.library.js_interop) 'package:life_pilot/family_handbook/family_password_derivation_web.dart';

const _expected =
    'e1be110e7abf99a39581c1048bd53fd9768766a81f7430e65b4ea651133aaea5';

/// Synthetic fixture also generated with Node's built-in PBKDF2. Shared by
/// the Flutter test and a standalone check of the compiled JS adapter.
Future<void> verifyFamilyPasswordDerivation() async {
  final salt = Uint8List.fromList(List.generate(16, (index) => index));
  var yielded = false;
  Timer.run(() => yielded = true);
  final key = await deriveFamilyPasswordKey('Mina test 通行片語', salt);
  try {
    if (!yielded) throw StateError('The timer did not run during derivation');
    if (key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join() !=
        _expected) {
      throw StateError('The derived key changed from the existing format');
    }
  } finally {
    key.fillRange(0, key.length, 0);
  }
}

Future<void> main() async {
  await verifyFamilyPasswordDerivation();
  // ignore: avoid_print
  print('Mina browser fixture passed');
}
