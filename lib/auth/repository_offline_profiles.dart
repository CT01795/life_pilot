import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';

final class RepositoryOfflineProfiles {
  RepositoryOfflineProfiles(this.store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final LocalDataStore store;
  final DateTime Function() _clock;
  static const validity = Duration(days: 7);
  static const _attemptLimit = 5;
  static const _lockout = Duration(minutes: 15);
  static final _pinPattern = RegExp(r'^\d{8,12}$');
  bool _unlocking = false;

  Future<List<OfflineProfile>> available() async {
    final profiles = <OfflineProfile>[];
    for (final row in await store.localOfflineProfileRows()) {
      try {
        final profile = OfflineProfile.fromRow(row);
        if (profile.hasUsableWorkspace && profile.validAt(_clock())) {
          profiles.add(profile);
        }
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    profiles.sort((a, b) => a.account.compareTo(b.account));
    return profiles;
  }

  Future<void> enroll({
    required String account,
    required String userId,
    required String pin,
    required DateTime? planEnd,
    required bool Function() isCurrent,
    bool eligible = true,
    Map<String, DateTime?> modules = const {},
  }) async {
    if (!_pinPattern.hasMatch(pin)) throw const FormatException('offline_pin');
    final now = _clock().toUtc();
    final horizon = now.add(validity);
    final end = planEnd != null && planEnd.isBefore(horizon)
        ? planEnd
        : horizon;
    if (!isCurrent() || (eligible && !end.isAfter(now))) {
      throw StateError('offline_not_eligible');
    }
    final random = Random.secure();
    final salt = List<int>.generate(24, (_) => random.nextInt(256));
    final proof = await compute(_derive, (pin, salt));
    await store.replaceOfflineProfile(account, {
      'version': 1,
      'account': account,
      'user_id': userId,
      'verified_at': now.toIso8601String(),
      'expires_at': eligible && end.isAfter(now)
          ? end.toUtc().toIso8601String()
          : null,
      'salt': base64Encode(salt),
      'proof': base64Encode(proof),
      'failure_count': 0,
      'offline_modules': OfflineProfile.encodeModules(modules),
    }, isCurrent: isCurrent);
  }

  Future<OfflineProfile?> unlock(String account, String pin) async {
    if (_unlocking || !_pinPattern.hasMatch(pin)) return null;
    _unlocking = true;
    try {
      final row = await store.offlineProfileRow(account);
      if (row == null || row['version'] != 1) return null;
      final profile = OfflineProfile.fromRow(row);
      final now = _clock();
      final blockedUntil = DateTime.tryParse('${row['blocked_until'] ?? ''}');
      if (!profile.hasUsableWorkspace ||
          !profile.validAt(now) ||
          (blockedUntil != null && now.isBefore(blockedUntil)) ||
          profile.account != account ||
          (!profile.isFamilyHandbookOnly &&
              await store.preferredLocation(account) !=
                  DataStorageLocation.local)) {
        return null;
      }
      final proof = await compute(_derive, (
        pin,
        base64Decode(row['salt'] as String),
      ));
      final expected = base64Decode(row['proof'] as String);
      final matches = _same(proof, expected);
      final saved = await store.updateOfflinePinAttempts(
        account,
        expected: row,
        matched: matches,
        limit: _attemptLimit,
        now: _clock(),
        lockout: _lockout,
      );
      return saved && matches && profile.validAt(_clock()) ? profile : null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } finally {
      _unlocking = false;
    }
  }

  Future<void> remove(String account, {String? credentialId}) =>
      store.removeOfflineProfile(account, credentialId: credentialId);

  Future<bool> retained(OfflineProfile profile) async {
    final row = await store.offlineProfileRow(profile.account);
    final end = DateTime.tryParse('${row?['expires_at'] ?? ''}');
    return profile.hasUsableWorkspace &&
        row?['version'] == 1 &&
        row?['salt'] == profile.credentialId &&
        row?['user_id'] == profile.userId &&
        mapEquals(
          OfflineProfile.decodeModules(row?['offline_modules']),
          profile.modules,
        ) &&
        end != null &&
        _clock().isBefore(end) &&
        (profile.isFamilyHandbookOnly ||
            await store.preferredLocation(profile.account) ==
                DataStorageLocation.local);
  }

  Future<void> renew(
    String account,
    String userId, {
    required bool eligible,
    required DateTime? planEnd,
    required bool Function() isCurrent,
    Map<String, DateTime?> modules = const {},
  }) {
    final now = _clock().toUtc();
    final horizon = now.add(validity);
    final end = planEnd != null && planEnd.isBefore(horizon)
        ? planEnd
        : horizon;
    return store.renewOfflineProfile(
      account,
      userId,
      verifiedAt: now,
      expiresAt: eligible && end.isAfter(now) ? end : null,
      isCurrent: isCurrent,
      modules: OfflineProfile.encodeModules(modules),
    );
  }

  static bool _same(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    var diff = 0;
    for (var i = 0; i < left.length; i++) {
      diff |= left[i] ^ right[i];
    }
    return diff == 0;
  }
}

// PBKDF2-HMAC-SHA256 (one 32-byte block), deliberately not a fast PIN hash.
List<int> _derive((String, List<int>) input) {
  final hmac = Hmac(sha256, utf8.encode(input.$1));
  var u = hmac.convert([...input.$2, 0, 0, 0, 1]).bytes;
  final result = Uint8List.fromList(u);
  for (var round = 1; round < 210000; round++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= u[j];
    }
  }
  return result;
}
