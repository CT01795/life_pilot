import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart';

import 'family_password_parameters.dart';

Future<Uint8List> deriveFamilyPasswordKey(String password, Uint8List salt) =>
    compute(_deriveKey, (password, salt));

Uint8List _deriveKey((String, Uint8List) input) {
  final password = Uint8List.fromList(utf8.encode(input.$1));
  try {
    return (PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))..init(
          Pbkdf2Parameters(
            input.$2,
            familyPasswordIterations,
            familyPasswordKeyBytes,
          ),
        ))
        .process(password);
  } finally {
    password.fillRange(0, password.length, 0);
  }
}
