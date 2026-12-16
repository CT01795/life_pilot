import 'package:supabase_flutter/supabase_flutter.dart';

import 'repository_family_vault.dart';

final class RepositoryFamilyCloud implements FamilyVaultStore {
  const RepositoryFamilyCloud(this.client, this.owner);
  final SupabaseClient client;
  final String owner;
  static const _indexPageSize = 600;

  @override
  Future<FamilyJson?> header() async {
    final row = await client
        .from('family_handbook_vaults')
        .select('envelope')
        .eq('owner_id', owner)
        .maybeSingle();
    return row == null
        ? null
        : Map<String, dynamic>.from(row['envelope'] as Map);
  }

  @override
  Future<List<FamilyJson>> index(FamilyGuard guard) async {
    final result = <FamilyJson>[];
    String? after;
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
      // Ask for a count only on the first request. Most vaults fit in one
      // batch; the count also distinguishes a server-side cap from EOF.
      if (after == null) {
        final first = await request.count(CountOption.exact);
        guard();
        result.addAll(first.data.map(Map<String, dynamic>.from));
        if (first.data.isEmpty || result.length >= first.count) return result;
        after = first.data.last['id'] as String;
        continue;
      }
      final page = await request;
      guard();
      if (page.isEmpty) return result;
      result.addAll(page.map(Map<String, dynamic>.from));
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
