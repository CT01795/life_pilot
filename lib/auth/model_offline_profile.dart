/// Device-local authorization, not a server session or credential.
final class OfflineProfile {
  const OfflineProfile(
    this.account,
    this.userId,
    this.verifiedAt,
    this.expiresAt,
    this.credentialId,
  );

  final String account;
  final String userId;
  final DateTime verifiedAt;
  final DateTime expiresAt;
  final String credentialId;

  bool validAt(DateTime now) =>
      !now.isBefore(verifiedAt) && now.isBefore(expiresAt);

  factory OfflineProfile.fromRow(Map<String, Object?> row) => OfflineProfile(
    row['account'] as String,
    row['user_id'] as String,
    DateTime.parse(row['verified_at'] as String),
    DateTime.parse(row['expires_at'] as String),
    row['salt'] as String,
  );
}
