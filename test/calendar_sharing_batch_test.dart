import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/calendar/model_calendar_sharing_failure.dart';
import 'package:life_pilot/calendar/service_calendar_sharing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/supabase.dart';

void main() {
  late Database database;
  late LocalDataStore store;
  late SupabaseClient client;
  late ServiceCalendarSharing service;
  late List<Map<String, dynamic>> requests;
  late List<String> endpoints;
  void Function()? onRequest;
  var failure = false;
  var wholeCalendar = false;
  setUp(() async {
    database = await databaseFactoryMemory.openDatabase('sharing-batch');
    store = LocalDataStore.withDatabase(database);
    await store.setPreferredLocation(
      'one@example.com',
      DataStorageLocation.cloud,
    );
    requests = [];
    endpoints = [];
    onRequest = null;
    failure = false;
    wholeCalendar = false;
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        final endpoint = request.url.pathSegments.last;
        endpoints.add(endpoint);
        requests.add(
          Map<String, dynamic>.from(
            (jsonDecode(request.body) as Map?) ?? const {},
          ),
        );
        onRequest?.call();
        return http.Response(
          jsonEncode(
            failure
                ? {'code': 'P0001', 'message': 'DUPLICATE_INVITATION'}
                : switch (endpoint) {
                    'get_my_calendar_sharing_panel' => {
                      'whole_calendar_available': wholeCalendar,
                      'share_usage': {'used': 0, 'quota': 10},
                      'invitations': [
                        {
                          'id': 'one',
                          'shared_by': 'one@example.com',
                          'invited_email': 'two@example.com',
                          'status': 'accepted',
                          'event_count': 2,
                        },
                        if (wholeCalendar)
                          {
                            'id': 'whole',
                            'shared_by': 'one@example.com',
                            'invited_email': 'two@example.com',
                            'status': 'pending',
                            'whole_calendar': true,
                          },
                      ],
                    },
                    'get_my_sent_calendar_share_event_page' => {
                      'events': [
                        {
                          'invitation_id': 'one',
                          'event_id': requests.last['p_after'] == null
                              ? 'e1'
                              : 'e2',
                          'event_name': 'One',
                        },
                      ],
                      'next_cursor': requests.last['p_after'] == null
                          ? {'date': 'infinity', 'name': 'One', 'id': 'e1'}
                          : null,
                    },
                    'mutate_shared_calendar_event' => {
                      'id': 'event',
                      'account': 'two@example.com',
                      'name': 'Updated event',
                      'start_date': '2026-12-20T00:00:00Z',
                    },
                    _ => {'ok': true},
                  },
          ),
          failure ? 400 : 200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    supabase = client;
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'token_type': 'bearer',
        'user': {
          'id': 'owner',
          'email': 'one@example.com',
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
    service = ServiceCalendarSharing(localStore: store);
  });
  tearDown(() async {
    await client.dispose();
    await database.close();
  });
  test(
    'sharing summary only reads counts; details are scoped to one invitation',
    () async {
      final state = await service.load(visibleEvents: []);
      expect(endpoints, ['get_my_calendar_sharing_panel']);
      expect(state.shareUsage?.used, 0);
      expect(state.shareUsage?.quota, 10);
      expect(state.sent.single.eventCount, 2);
      final events = await service.loadSentInvitationEvents(
        state.sent.single.id,
      );
      expect(endpoints.last, 'get_my_sent_calendar_share_event_page');
      expect(requests.last, {'p_invitation_id': 'one', 'p_after': null});
      expect(events.events.single.eventId, 'e1');
      final next = await service.loadSentInvitationEvents(
        'one',
        after: events.next,
      );
      expect(requests.last['p_after'], {
        'date': 'infinity',
        'name': 'One',
        'id': 'e1',
      });
      expect(next.events.single.eventId, 'e2');
      expect(next.next, isNull);
    },
  );
  test(
    'whole sharing has separate invitations, mutations and revocation',
    () async {
      wholeCalendar = true;
      final state = await service.load(visibleEvents: []);
      expect(state.wholeCalendarAvailable, isTrue);
      expect(state.sent.map((item) => item.wholeCalendar), [false, true]);
      await service.inviteEditors(['two@example.com']);
      expect(endpoints.last, 'invite_calendar_editors');
      expect(requests.last, {
        'p_emails': ['two@example.com'],
      });
      await service.respondToEditor('whole', accept: true);
      expect(endpoints.last, 'respond_calendar_editor_invitation');
      await service.revokeEditor('whole');
      expect(endpoints.last, 'revoke_calendar_editor_invitation');

      final original = EventItem(id: 'event', account: 'two@example.com')
        ..sharedCalendarEditable = true;
      expect(original.copyWith().sharedCalendarEditable, isTrue);
      expect(original.copyWith(newId: 'new').sharedCalendarEditable, isFalse);
      final saved = await service.mutateEditorEvent(
        original,
        replacement: original.copyWith(newName: 'Updated event'),
      );
      expect(saved.account, 'two@example.com');
      expect(saved.sharedCalendarEditable, isTrue);
      expect(requests.last['p_owner'], 'two@example.com');
      expect(requests.last['p_event_id'], 'event');
      expect(
        (requests.last['p_fields'] as Map).keys,
        isNot(contains('sharedCalendarEditable')),
      );
      await service.mutateEditorEvent(original);
      expect(requests.last['p_fields'], isNull);
    },
  );
  test(
    'event IDs are enumerated once and reused across all recipients',
    () async {
      var passes = 0;
      Iterable<String> ids() sync* {
        if (++passes > 1) throw StateError('Repeated event selection scan');
        yield 'a';
        yield 'b';
      }

      await service.inviteAll([
        ' two@example.com ',
        'three@example.com',
      ], ids());
      expect(passes, 1);
      expect(requests, hasLength(1));
      expect(requests.single['p_invited_emails'], [
        'two@example.com',
        'three@example.com',
      ]);
      expect(requests.single['p_event_ids'], ['a', 'b']);
    },
  );
  test(
    'caller mutations during a request do not alter the remaining batch',
    () async {
      final recipients = ['two@example.com', 'three@example.com'];
      final ids = ['a', 'b'];
      onRequest = () {
        recipients.clear();
        ids.clear();
      };
      await service.inviteAll(recipients, ids);
      expect(requests, hasLength(1));
      expect(requests.single['p_invited_emails'], [
        'two@example.com',
        'three@example.com',
      ]);
      expect(requests.single['p_event_ids'], ['a', 'b']);
    },
  );
  test(
    'server failure retains translation and stops subsequent recipients',
    () async {
      failure = true;
      await expectLater(
        service.inviteAll(['two@example.com', 'three@example.com'], ['a']),
        throwsA(
          isA<CalendarSharingFailure>().having(
            (e) => e.code,
            'code',
            'duplicate',
          ),
        ),
      );
      expect(requests, hasLength(1));
    },
  );
  test('local mode is still rejected before sending requests', () async {
    await store.setPreferredLocation(
      'one@example.com',
      DataStorageLocation.local,
    );
    await expectLater(
      service.inviteAll(['two@example.com'], ['a']),
      throwsStateError,
    );
    expect(requests, isEmpty);
  });
  test('empty recipients do not traverse event IDs or send requests', () async {
    Iterable<String> ids() sync* {
      throw StateError('No recipients');
    }

    await service.inviteAll([], ids());
    expect(requests, isEmpty);
  });
}
