import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/text_normalization.dart';

/// Read only the IDs needed by the open calendar day, not memory payloads.
class RepositoryCalendarMemoryStatus {
  const RepositoryCalendarMemoryStatus();

  Future<Set<String>> cloudIds(String account, Set<String> ids) async {
    if (ids.isEmpty) return {};
    final client = supabase;
    final user = client.auth.currentUser;
    if (user == null || !normalizedTextEquals(user.email, account)) {
      throw StateError('Calendar memory account changed');
    }
    final result = <String>{};
    final ordered = ids.toList(growable: false);
    for (var offset = 0; offset < ordered.length; offset += 80) {
      if (client.auth.currentUser?.id != user.id) {
        throw StateError('Calendar memory account changed');
      }
      final rows = await client
          .from(TableNames.memoryTrace)
          .select(Fields.id)
          .eq(Fields.account, account)
          .inFilter(Fields.id, ordered.skip(offset).take(80).toList());
      result.addAll(rows.map((row) => row[Fields.id] as String));
    }
    if (client.auth.currentUser?.id != user.id) {
      throw StateError('Calendar memory account changed');
    }
    return result;
  }
}
