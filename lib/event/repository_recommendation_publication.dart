import 'package:supabase_flutter/supabase_flutter.dart';

class RepositoryRecommendationPublication {
  const RepositoryRecommendationPublication(this._client);

  final SupabaseClient _client;

  Future<void> unpublish({
    required String kind,
    required String id,
    required String account,
  }) async {
    await _client.rpc(
      'unpublish_my_recommendation',
      params: {'p_kind': kind, 'p_id': id, 'p_expected_account': account},
    );
  }
}
