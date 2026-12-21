import 'package:flutter/foundation.dart';

import 'model_family_recovery.dart';
import 'repository_family_vault.dart';
import 'service_family_recovery.dart';

final class ControllerFamilyRecovery {
  const ControllerFamilyRecovery(this.vault, this._device, this._review);
  final RepositoryFamilyVault vault;
  final ServiceFamilyRecoveryDevice _device;
  final ServiceFamilyRecoveryReview _review;

  Future<Uint8List> pairingKey() => _device.publicKey();

  Future<void> prepare(
    FamilyStorage storage,
    Uint8List publicKey,
    FamilyGuard guard,
  ) async {
    final bytes = await prepareTransfer(storage, publicKey, guard);
    guard();
    await _device.saveTransferFile(bytes);
  }

  Future<Uint8List> prepareTransfer(
    FamilyStorage storage,
    Uint8List publicKey,
    FamilyGuard guard,
  ) async {
    final fingerprint = ServiceFamilyRecoveryDevice.fingerprint(publicKey);
    final backup = await vault.createRecoveryBackup(
      storage,
      fingerprint,
      (id, vaultId) => _review.register(id, vaultId, fingerprint),
      (secret) => _device.wrap(publicKey, secret),
      guard,
    );
    guard();
    final bytes = backup.encode();
    await _review.seal(backup.id, bytes);
    guard();
    return bytes;
  }

  Future<FamilyRecoveryBackup?> read(FamilyGuard guard) async {
    final bytes = await _device.read();
    guard();
    return bytes == null ? null : FamilyRecoveryBackup.decode(bytes);
  }

  Future<FamilyRecoveryBackup> install(
    Uint8List bytes,
    FamilyGuard guard,
  ) async {
    final backup = FamilyRecoveryBackup.decode(bytes);
    await _checkDevice(backup, guard);
    if (!await _review.verify(backup.id, backup.fingerprint, bytes)) {
      throw const FormatException('Backup could not be verified');
    }
    guard();
    await _device.save(bytes);
    guard();
    return backup;
  }

  Future<void> _checkDevice(
    FamilyRecoveryBackup backup,
    FamilyGuard guard,
  ) async {
    guard();
    final key = await _device.publicKey();
    guard();
    if (ServiceFamilyRecoveryDevice.fingerprint(key) != backup.fingerprint) {
      throw const FormatException('Backup is for another device');
    }
  }

  Future<String> request(FamilyRecoveryBackup backup, FamilyGuard guard) async {
    await _checkDevice(backup, guard);
    if (!await _review.verify(backup.id, backup.fingerprint, backup.encode())) {
      throw const FormatException('Backup could not be verified');
    }
    guard();
    return _review.request(backup.id, backup.fingerprint);
  }

  Future<List<Map<String, dynamic>>> reviews() => _review.list();
  Future<void> review(String request, bool approve) =>
      _review.review(request, approve);

  /// Returns false if the write succeeded, but closing the approval needs retry.
  Future<bool?> restore(
    FamilyRecoveryBackup backup,
    String password,
    FamilyGuard guard,
  ) async {
    if (await vault.recoveryAlreadySaved(backup, guard)) return false;
    final requestId = await request(backup, guard);
    guard();
    final factor = await _review.release(
      requestId,
      backup.id,
      backup.fingerprint,
    );
    guard();
    if (factor == null) return null;
    await vault.restoreRecoveryBackup(
      backup.cloud ? FamilyStorage.cloud : FamilyStorage.device,
      backup,
      factor,
      _device.unwrap,
      password,
      guard,
    );
    try {
      guard();
      await finish(backup, guard);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cleanupPending(FamilyRecoveryBackup backup, FamilyGuard guard) =>
      vault.recoveryAlreadySaved(backup, guard);

  Future<void> finish(FamilyRecoveryBackup backup, FamilyGuard guard) async {
    await _review.complete(backup.id);
    guard();
    await _device.remove();
  }
}
