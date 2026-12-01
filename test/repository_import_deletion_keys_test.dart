import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/repository_import_deletion_keys.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'import excludes images and returns only duplicate candidate indices',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            '[0]',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      final repository = RepositoryImportDeletionKeys(client);
      expect(await repository.duplicateIndices([]), isEmpty);
      expect(requests, isEmpty);
      final candidates = List.generate(
        201,
        (i) => EventItem(
          id: 'event-$i',
          name: 'Sample',
          city: 'Taipei',
          location: 'Park',
          startDate: DateTime(2026, 11, 3),
          startTime: const TimeOfDay(hour: 9, minute: 0),
          masterGraphUrl: 'image',
        ),
      );
      expect(await repository.duplicateIndices(candidates), {0, 200});
      expect(requests, hasLength(2));
      final params = jsonDecode(requests.first.body) as Map;
      final batch = params['p_candidates'] as List;
      expect(batch, hasLength(200));
      expect(batch.first, {
        'id': 'event-0',
        'name': 'Sample',
        'city': 'Taipei',
        'location': 'Park',
        'start_date': '2026-11-03',
        'start_time': '09:00',
        'master_url': null,
      });
      expect(
        requests.first.url.path,
        endsWith('/get_public_event_duplicate_candidate_indices'),
      );
      expect(
        (jsonDecode(requests.last.body)['p_candidates'] as List).single['id'],
        'event-200',
      );
    },
  );
}
