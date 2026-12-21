import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class ServiceFamilyRecoveryReview {
  const ServiceFamilyRecoveryReview(this._client, this._owner);
  final SupabaseClient _client;
  final String _owner;

  Future<dynamic> _call(String name, [Map<String, dynamic>? params]) async {
    if (_client.auth.currentUser?.id != _owner) {
      throw StateError('Account changed');
    }
    final value = await _client.rpc(name, params: params);
    if (_client.auth.currentUser?.id != _owner) {
      throw StateError('Account changed');
    }
    return value;
  }

  Future<String> register(String id, String vault, String fingerprint) async =>
      await _call('register_family_handbook_backup', {
            'p_backup': id,
            'p_vault': vault,
            'p_device_fingerprint': fingerprint,
          })
          as String;

  Future<String> request(String id, String fingerprint) async =>
      await _call('request_family_handbook_backup', {
            'p_backup': id,
            'p_fingerprint': fingerprint,
          })
          as String;

  Future<void> seal(String id, Uint8List bytes) async {
    await _call('seal_family_handbook_backup', {
      'p_backup': id,
      'p_digest': sha256.convert(bytes).toString(),
    });
  }

  Future<bool> verify(String id, String fingerprint, Uint8List bytes) async =>
      await _call('verify_family_handbook_backup', {
        'p_backup': id,
        'p_fingerprint': fingerprint,
        'p_digest': sha256.convert(bytes).toString(),
      }) ==
      true;

  Future<List<Map<String, dynamic>>> list() async =>
      (await _call('list_family_handbook_recovery_requests') as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList(growable: false);

  Future<void> review(String request, bool approve) async {
    await _call('review_family_handbook_recovery', {
      'p_request': request,
      'p_approve': approve,
    });
  }

  Future<String?> release(
    String request,
    String backup,
    String fingerprint,
  ) async =>
      await _call('release_family_handbook_backup', {
            'p_request': request,
            'p_backup': backup,
            'p_fingerprint': fingerprint,
          })
          as String?;

  Future<void> complete(String backup) async {
    await _call('complete_family_handbook_backup', {'p_backup': backup});
  }
}

final class ServiceFamilyRecoveryDevice {
  const ServiceFamilyRecoveryDevice(this._owner);
  final String _owner;
  static const _channel = MethodChannel('life_pilot/family_recovery');

  static bool get enabled =>
      const bool.fromEnvironment('FAMILY_ANDROID_RECOVERY') &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  static String fingerprint(Uint8List publicKey) =>
      sha256.convert(publicKey).toString();

  Future<T?> _invoke<T>(String action, [Map<String, Object>? params]) =>
      _channel.invokeMethod<T>(action, {'owner': _owner, ...?params});

  Future<Uint8List> publicKey() async =>
      (await _invoke<Uint8List>('publicKey'))!;
  Future<Uint8List> wrap(Uint8List key, Uint8List secret) async =>
      (await _invoke<Uint8List>('wrap', {'publicKey': key, 'secret': secret}))!;
  Future<Uint8List> unwrap(Uint8List wrapped) async {
    // Platform messages can expose a read-only byte view. The repository
    // owns and clears the writable copy once it finishes the operation.
    return Uint8List.fromList(
      (await _invoke<Uint8List>('unwrap', {'wrapped': wrapped}))!,
    );
  }
  Future<void> save(Uint8List bytes) =>
      _invoke<void>('saveBackup', {'bytes': bytes});
  Future<void> saveTransferFile(Uint8List bytes) =>
      _invoke<void>('saveTransferFile', {'bytes': bytes});
  Future<Uint8List?> read() => _invoke<Uint8List>('readBackup');
  Future<void> remove() => _invoke<void>('removeBackup');
}
