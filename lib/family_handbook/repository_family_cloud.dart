import 'package:supabase_flutter/supabase_flutter.dart';

import 'repository_family_vault.dart';

final class RepositoryFamilyCloud implements FamilyVaultStore {
  const RepositoryFamilyCloud(
    this.client,
    this.owner, {
    this.readTimeout = const Duration(seconds: 20),
  });
  final SupabaseClient client;
  final String owner;
  final Duration readTimeout;
  static const _indexPageSize = 600;

  @override
  Future<FamilyJson?> header() async {
    final row = await client
        .from('family_handbook_vaults')
        .select('envelope')
        .eq('owner_id', owner)
        .maybeSingle()
        .timeout(readTimeout);
    return row == null
        ? null
        : Map<String, dynamic>.from(row['envelope'] as Map);
  }

  @override
  Future<List<FamilyJson>> index(FamilyGuard guard) async {
    final result = <FamilyJson>[];
    String? after;
    var remainingEstimate = 0;
    var batchSize = _indexPageSize;
    while (true) {
      guard();
      if (client.auth.currentUser?.id != owner) {
        throw const FamilyVaultException(FamilyVaultError.unavailable);
      }
      var query = client
          .from('family_handbook_entries')
          .select(
            'id:entry_id,version:envelope->>version,index:envelope->>index',
          )
          .eq('owner_id', owner);
      if (after != null) query = query.gt('entry_id', after);
      final request = query.order('entry_id').limit(_indexPageSize);
      // Count the initial window and the likely final window only. A count
      // scoped to the current cursor avoids a trailing empty request without
      // treating the old count as an authoritative limit after concurrent writes.
      if (after == null || remainingEstimate <= batchSize) {
        final page = await request
            .count(CountOption.exact)
            .timeout(readTimeout);
        guard();
        result.addAll(page.data);
        if (page.data.isEmpty || page.data.length >= page.count) return result;
        batchSize = page.data.length;
        remainingEstimate = page.count - batchSize;
        after = page.data.last['id'] as String;
        continue;
      }
      final page = await request.timeout(readTimeout);
      guard();
      if (page.isEmpty) return result;
      result.addAll(page);
      batchSize = page.length;
      remainingEstimate -= batchSize;
      after = page.last['id'] as String;
    }
  }

  @override
  Future<FamilyJson?> record(String id) async {
    final row = await client
        .from('family_handbook_entries')
        .select('envelope')
        .eq('owner_id', owner)
        .eq('entry_id', id)
        .maybeSingle();
    return row == null
        ? null
        : Map<String, dynamic>.from(row['envelope'] as Map);
  }

  @override
  Future<FamilyJson?> snapshot() async {
    final result = await client.rpc('read_my_family_handbook_snapshot');
    return result == null ? null : Map<String, dynamic>.from(result as Map);
  }

  @override
  Future<bool> replace(
    String? expected,
    FamilyJson snapshot,
    FamilyGuard guard,
  ) async {
    guard();
    return await client.rpc(
          'replace_my_family_handbook_snapshot',
          params: {'p_expected': expected, 'p_snapshot': snapshot},
        ) ==
        true;
  }

  @override
  Future<bool> removeVault({
    required String vault,
    required String version,
    required FamilyGuard guard,
  }) async {
    guard();
    return await client.rpc(
          'remove_my_family_handbook_after_move',
          params: {'p_vault': vault, 'p_version': version},
        ) ==
        true;
  }

  @override
  Future<bool> mutate({
    required String vault,
    required String id,
    required String? expected,
    required FamilyJson? entry,
    required FamilyGuard guard,
  }) async {
    guard();
    return await client.rpc(
          'mutate_my_family_handbook_entry',
          params: {
            'p_vault': vault,
            'p_id': id,
            'p_expected': expected,
            'p_entry': entry,
          },
        ) ==
        true;
  }
}
