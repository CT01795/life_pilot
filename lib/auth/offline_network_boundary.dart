/// Restrict the application's shared network clients while a local profile is
/// unlocked. Only the account verification requests may reconnect.
abstract final class OfflineNetworkBoundary {
  static bool active = false;

  static bool allowsSupabase(String method, Uri uri) {
    if (!active) return true;
    return (method == 'GET' && uri.path == '/auth/v1/user') ||
        (method == 'POST' &&
            uri.path == '/auth/v1/token' &&
            uri.queryParameters['grant_type'] == 'refresh_token') ||
        (method == 'POST' &&
            uri.path == '/rest/v1/rpc/is_my_life_pilot_account_disabled');
  }
}
