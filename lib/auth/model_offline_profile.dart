import 'package:life_pilot/auth/model_family_handbook_access.dart';

/// Device-local authorization, not a server session or credential.
final class OfflineProfile {
  const OfflineProfile(
    this.account,
    this.userId,
    this.verifiedAt,
    this.expiresAt,
    this.credentialId, {
    this.modules = const {},
  });

  final String account;
  final String userId;
  final DateTime verifiedAt;
  final DateTime expiresAt;
  final String credentialId;
  final Map<String, DateTime?> modules;
  static const familyHandbook = 'familyHandbook';
  static const familyHandbookOnly = 'familyHandbookOnly';
  // The presence of the old "handbook only" marker never grants access to
  // the general workspace, even after a stale handbook grant is rejected.
  bool get isFamilyHandbookOnly => modules.containsKey(familyHandbookOnly);

  bool get hasUsableWorkspace =>
      !isFamilyHandbookOnly ||
      (allowsModule(familyHandbookOnly) && allowsModule(familyHandbook));

  bool allowsModule(String key, [DateTime? now]) =>
      ((key != familyHandbook && key != familyHandbookOnly) ||
          FamilyHandbookAccess.matchesAccount(account)) &&
      modules.containsKey(key) &&
      (modules[key]?.isAfter(now ?? DateTime.now()) ?? true);

  bool allowsResource(String resource) {
    if (isFamilyHandbookOnly) return false;
    final module = resource.startsWith('point_record_')
        ? 'pointsRecord'
        : resource.startsWith('game_') || resource == 'local_game_list_cache'
        ? 'game'
        : null;
    return module == null || allowsModule(module);
  }

  void requireResource(String resource) {
    if (!allowsResource(resource)) {
      throw StateError('offline_module_not_authorized');
    }
  }

  bool validAt(DateTime now) =>
      !now.isBefore(verifiedAt) && now.isBefore(expiresAt);

  factory OfflineProfile.fromRow(Map<String, Object?> row) => OfflineProfile(
    row['account'] as String,
    row['user_id'] as String,
    DateTime.parse(row['verified_at'] as String),
    DateTime.parse(row['expires_at'] as String),
    row['salt'] as String,
    modules: Map.unmodifiable(decodeModules(row['offline_modules'])),
  );

  static Map<String, DateTime?> decodeModules(Object? value) => {
    if (value is Map)
      for (final key in const [
        'pointsRecord',
        'game',
        familyHandbook,
        familyHandbookOnly,
      ])
        if (value.containsKey(key) &&
            (value[key] == null || DateTime.tryParse('${value[key]}') != null))
          key: DateTime.tryParse('${value[key] ?? ''}'),
  };

  static Map<String, String?> encodeModules(Map<String, DateTime?> value) => {
    for (final entry in value.entries)
      entry.key: entry.value?.toUtc().toIso8601String(),
  };
}
