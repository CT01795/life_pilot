import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('manual submission does not inherit legacy reuse heuristics', () {
    expect(
      EventItem(
        account: AuthConstants.systemEventOwnerEmail,
        masterUrl: 'https://www.facebook.com/example',
        description: 'Description written by the submitter',
      ).requiresReuseReview,
      isFalse,
    );
    expect(
      EventItem(source: 'https://example.com/import').requiresReuseReview,
      isTrue,
    );
  });

  for (final table in [
    TableNames.recommendEvents,
    TableNames.recommendPlaces,
  ]) {
    test('loads the actual review path for projected $table rows', () async {
      const standard = 'standard';
      const legacy = 'legacy';
      final listRows = [
        {
          'id': standard,
          'account': AuthConstants.systemEventOwnerEmail,
          'launch_reuse_credit': 'Stale credit',
        },
        {
          'id': legacy,
          'master_url': 'https://www.facebook.com/example',
          'description': 'Legacy imported text',
        },
        {
          'id': 'known-standard',
          'account': AuthConstants.systemEventOwnerEmail,
          'launch_preexisting_recommendation': false,
        },
      ];
      final reads = <Uri>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-key',
        httpClient: MockClient((request) async {
          final path = request.url.path;
          Object response;
          if (path.endsWith('/auth/v1/token')) {
            response = {
              'access_token': 'test-access-token',
              'refresh_token': 'test-refresh-token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': 'test-admin',
                'aud': 'authenticated',
                'app_metadata': {'role': AuthConstants.adminRole},
              },
            };
          } else if (path.endsWith('/rpc/life_pilot_run_daily_cleanup')) {
            response = true;
          } else {
            reads.add(request.url);
            if (path.endsWith('/rpc/get_filtered_$table')) {
              response = listRows;
            } else {
              expect(path, endsWith('/rest/v1/$table'));
              final ids = request.url.queryParameters['id']!;
              expect(ids, contains(standard));
              expect(ids, contains(legacy));
              expect(ids, isNot(contains('known-standard')));
              response = [
                {
                  'id': standard,
                  'source': null,
                  'launch_preexisting_recommendation': false,
                  'launch_reuse_credit': null,
                },
                {'id': legacy, 'launch_preexisting_recommendation': true},
              ];
            }
          }
          return http.Response(
            jsonEncode(response),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      supabase = client;
      await client.auth.signInWithPassword(
        email: 'admin@example.com',
        password: 'test-password',
      );

      final events = (await ServiceEvent().getEvents(tableName: table))!;
      expect(reads, hasLength(2));
      expect(events.map((event) => event.requiresReuseReview), [
        false,
        true,
        false,
      ]);
      expect(events.first.reuseCredit, isNull);
    });
  }
}
