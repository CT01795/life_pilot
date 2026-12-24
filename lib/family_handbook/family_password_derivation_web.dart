import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'family_password_parameters.dart';

@JS('globalThis.crypto')
external _BrowserCrypto? get _crypto;

extension type _BrowserCrypto(JSObject _) implements JSObject {
  external _SubtleCrypto? get subtle;
}

extension type _SubtleCrypto(JSObject _) implements JSObject {
  external JSPromise<JSObject> importKey(
    String format,
    JSUint8Array keyData,
    String algorithm,
    bool extractable,
    JSArray<JSString> usages,
  );

  external JSPromise<JSArrayBuffer> deriveBits(
    _Pbkdf2Parameters algorithm,
    JSObject key,
    int length,
  );
}

extension type _Pbkdf2Parameters._(JSObject _) implements JSObject {
  external factory _Pbkdf2Parameters({
    required String name,
    required String hash,
    required JSUint8Array salt,
    required int iterations,
  });
}

/// Web Crypto performs the existing derivation asynchronously. Flutter's
/// compute runs on the UI thread on web, so do not fall back to it here.
Future<Uint8List> deriveFamilyPasswordKey(
  String password,
  Uint8List salt,
) async {
  final subtle = _crypto?.subtle;
  if (subtle == null) throw UnsupportedError('Web Crypto is unavailable');
  final bytes = Uint8List.fromList(utf8.encode(password));
  final browserBytes = bytes.toJS;
  try {
    final key = await subtle
        .importKey(
          'raw',
          browserBytes,
          'PBKDF2',
          false,
          ['deriveBits'.toJS].toJS,
        )
        .toDart;
    final result = await subtle
        .deriveBits(
          _Pbkdf2Parameters(
            name: 'PBKDF2',
            hash: 'SHA-256',
            salt: salt.toJS,
            iterations: familyPasswordIterations,
          ),
          key,
          familyPasswordKeyBytes * 8,
        )
        .toDart;
    return result.toDart.asUint8List();
  } finally {
    // In Wasm the conversion can copy; clear both representations.
    final browserView = browserBytes.toDart;
    browserView.fillRange(0, browserView.length, 0);
    bytes.fillRange(0, bytes.length, 0);
  }
}
