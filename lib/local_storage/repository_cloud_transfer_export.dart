import 'package:life_pilot/utils/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Complete transfer data, never the image-free Excel projection.
/// Yielding pages avoids retaining a second full copy of every image in memory.
class RepositoryCloudTransferExport {
  RepositoryCloudTransferExport({SupabaseClient? client})
    : client = client ?? supabase;
  final SupabaseClient client;

  Stream<List<Map<String, dynamic>>> pages(String account) async* {
    final session = client.auth.currentSession;
    if (session == null ||
        session.user.email?.trim().toLowerCase() !=
            account.trim().toLowerCase()) {
      throw StateError('Transfer account changed');
    }
    void current() {
      if (client.auth.currentUser?.id != session.user.id ||
          client.auth.currentSession?.accessToken != session.accessToken) {
        throw StateError('Transfer account changed');
      }
    }

    final seen = <String>{};
    Map<String, String>? after;
    while (true) {
      current();
      final response = await client
          .rpc(
            'export_my_cloud_data_for_local_page',
            params: {'p_after': after, 'p_limit': 1000},
          )
          .timeout(const Duration(seconds: 30));
      current();
      if (response is! Map ||
          response['rows'] is! List ||
          !response.containsKey('next_cursor')) {
        throw const FormatException('Invalid transfer page');
      }
      final page = response['rows'] as List;
      final next = response['next_cursor'];
      if (page.isEmpty && next != null) {
        throw const FormatException('Empty transfer continuation');
      }
      final validated = <Map<String, dynamic>>[];
      for (final raw in page) {
        final table = raw['table_name'], record = raw['record'];
        if (table is! String || table.isEmpty || record is! Map) {
          throw const FormatException('Invalid transfer row');
        }
        final id = record['id'];
        if ((id is! String && id is! int) || id.toString().trim().isEmpty) {
          throw const FormatException('Invalid transfer ID');
        }
        if (!seen.add('$table::$id')) {
          throw const FormatException('Duplicate transfer row');
        }
        validated.add(Map<String, dynamic>.unmodifiable(raw));
      }
      if (next != null) {
        final last = validated.last;
        final lastId = (last['record'] as Map)['id'].toString();
        if (next is! Map ||
            next['table_name'] != last['table_name'] ||
            next['id'] != lastId ||
            (after?['table_name'] == next['table_name'] &&
                after?['id'] == next['id'])) {
          throw const FormatException('Invalid transfer continuation');
        }
        after = {'table_name': next['table_name'] as String, 'id': lastId};
      }
      if (validated.isNotEmpty) yield List.unmodifiable(validated);
      current();
      if (next == null) return;
    }
  }
}
