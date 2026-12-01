import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Check just the candidate identity columns, never download existing rows.
class RepositoryImportDeletionKeys {
  RepositoryImportDeletionKeys(this.client);
  final SupabaseClient client;
  static const _limit = 200;

  Future<Set<int>> duplicateIndices(List<EventItem> candidates) async {
    final indices = <int>{};
    for (var offset = 0; offset < candidates.length; offset += _limit) {
      final batch = candidates
          .skip(offset)
          .take(_limit)
          .toList(growable: false);
      final response = await client.rpc(
        'get_public_event_duplicate_candidate_indices',
        params: {
          'p_candidates': [
            for (final event in batch)
              {
                'id': event.id,
                'name': event.name,
                'start_date': event.startDate?.formatDateString(),
                'start_time': event.startTime?.formatTimeString(),
                'city': event.city,
                'location': event.location,
                'master_url': event.masterUrl,
              },
          ],
        },
      );
      if (response is! List) {
        throw const FormatException(
          'Invalid public event deduplication result',
        );
      }
      for (final index in response) {
        if (index is! int || index < 0 || index >= batch.length) {
          throw const FormatException('Invalid public event candidate index');
        }
        indices.add(offset + index);
      }
    }
    return indices;
  }
}
