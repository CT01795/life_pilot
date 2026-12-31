import 'package:life_pilot/auth/model_private_feature_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RepositoryPrivateFeatureAccess {
  const RepositoryPrivateFeatureAccess(this._client);

  final SupabaseClient _client;

  Future<PrivateFeatureAccess> read() async =>
      PrivateFeatureAccess.fromResponse(
        await _client
            .rpc('get_private_feature_access')
            .timeout(const Duration(seconds: 8)),
      );

  Future<PrivateFeatureAccess> save(
    PrivateFeature feature,
    bool enabled,
  ) async => PrivateFeatureAccess.fromResponse(
    await _client.rpc(
      'set_private_feature_admin_access',
      params: {'p_feature': feature.name, 'p_enabled': enabled},
    ),
  );
}
