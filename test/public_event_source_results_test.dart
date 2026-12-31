import 'dart:async';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/event/event_http_requester.dart';
import 'package:life_pilot/event/model_tourism_open_events.dart';
import 'package:life_pilot/event/public_event_refresh.dart';
import 'package:life_pilot/event/service_event_public.dart';
import 'package:life_pilot/utils/repository_cloud_gateway.dart';

const zip = TourismOpenEvents.feedUrl;
const culture =
    'https://cloud.culture.tw/frontsite/trans/SearchShowAction.do?method=doFindTypeJ&category=';

class _ResultsGateway extends RepositoryCloudGateway {
  _ResultsGateway(this.sources, {this.failSecondBatch = false});

  final List<String> sources;
  final bool failSecondBatch;
  final actions = <String>[];
  int batches = 0;

  @override
  Future<dynamic> rpc(
    String function, {
    Map<String, dynamic> params = const {},
  }) async {
    switch (function) {
      case 'get_approved_missing_public_event_sources':
        return sources;
      case 'life_pilot_public_event_refresh':
        final action = params['p_action'] as String;
        actions.add(action);
        return action == 'start' ? {'acquired': true, 'token': 'test'} : null;
      case 'life_pilot_import_public_events':
        expect(params['p_source_url'], zip);
        final events = params['p_events'] as List;
        for (final event in events) {
          expect(event['description'], isEmpty);
          expect(event['master_graph_url'], isNull);
          expect(event['is_approved'], isFalse);
        }
        batches++;
        if (failSecondBatch && batches == 2) {
          throw StateError('synthetic lost write response');
        }
        final duplicates = failSecondBatch ? 20 : 1;
        return {
          'received_rows': events.length,
          'inserted_rows': events.length - duplicates,
          'duplicate_rows': duplicates,
        };
      default:
        throw StateError('Unexpected RPC $function');
    }
  }
}

List<int> _zip(int count, {bool repeatingName = false}) {
  final year = DateTime.now().year + 1;
  final bytes = utf8.encode(
    jsonEncode({
      'Events': [
        for (var i = 0; i < count; i++)
          {
            'EventID': 'example-$i',
            'EventName': repeatingName && i == 2 ? 'Event 1' : 'Event $i',
            'StartDateTime': '$year-05-03T09:00:00+08:00',
            'Description': 'Do not store',
            'Images': [
              {'URL': 'https://example.test/cover'},
            ],
            'WebsiteURL': 'https://example.test/event/$i',
          },
      ],
    }),
  );
  return ZipEncoder().encode(
    Archive()..addFile(ArchiveFile('EventList.json', bytes.length, bytes)),
  )!;
}

void main() {
  test('overlapping attempts deliver independent source summaries', () async {
    final db = _ResultsGateway(['${culture}1']);
    final firstRead = Completer<void>();
    final finishOldRead = Completer<http.Response>();
    var requests = 0;
    final requester = EventHttpRequester(
      maxAttempts: 1,
      client: MockClient((_) async {
        if (++requests == 1) {
          firstRead.complete();
          return finishOldRead.future;
        }
        return http.Response('[]', 200);
      }),
    );
    addTearDown(requester.close);
    final service = ServiceEventPublic(
      httpRequester: requester,
      cloudGateway: db,
    );
    addTearDown(service.close);
    PublicEventRefreshSummary? oldSummary, newSummary;
    final old = service.fetchAndSaveAllEvents(
      onSummary: (value) => oldSummary = value,
    );
    final oldFailure = expectLater(old, throwsStateError);
    await firstRead.future;
    await service.fetchAndSaveAllEvents(
      onSummary: (value) => newSummary = value,
    );
    finishOldRead.complete(http.Response('unavailable', 503));
    await oldFailure;
    expect(oldSummary!.sources.single.failed, isTrue);
    expect(newSummary!.sources.single.fetched, 0);
    expect(newSummary!.sources.single.failed, isFalse);
  });

  test(
    'attributes read, inserted, duplicates, empty and failure to each source',
    () async {
      final db = _ResultsGateway([zip, '${culture}1', '${culture}2']);
      final httpRequester = EventHttpRequester(
        maxAttempts: 1,
        client: MockClient((request) async {
          if ('${request.url}' == zip) {
            return http.Response.bytes(_zip(4, repeatingName: true), 200);
          }
          if ('${request.url}' == '${culture}1') {
            return http.Response('[]', 200);
          }
          return http.Response('unavailable', 503);
        }),
      );
      addTearDown(httpRequester.close);
      final service = ServiceEventPublic(
        httpRequester: httpRequester,
        cloudGateway: db,
        duplicateIndices: (_) async => {0},
      );
      addTearDown(service.close);

      late PublicEventRefreshSummary summary;
      expect(
        await service.fetchAndSaveAllEvents(
          onSummary: (value) => summary = value,
        ),
        PublicEventRefreshExecution.performed,
      );
      final byUrl = {for (final r in summary.sources) r.url: r};
      expect(byUrl['${culture}1']!.fetched, 0);
      expect(byUrl['${culture}1']!.failed, isFalse);
      expect(byUrl['${culture}2']!.fetched, isNull);
      expect(byUrl['${culture}2']!.failed, isTrue);
      expect(byUrl[zip]!.fetched, 4);
      expect(byUrl[zip]!.duplicates, 3);
      expect(byUrl[zip]!.inserted, 1);
      expect(byUrl[zip]!.unconfirmedRows, 0);
      expect(db.actions, ['start', 'complete']);
    },
  );

  test('a late write error preserves confirmed earlier batches', () async {
    final db = _ResultsGateway([zip], failSecondBatch: true);
    final httpRequester = EventHttpRequester(
      client: MockClient((_) async => http.Response.bytes(_zip(201), 200)),
    );
    addTearDown(httpRequester.close);
    final service = ServiceEventPublic(
      httpRequester: httpRequester,
      cloudGateway: db,
      duplicateIndices: (_) async => {},
    );
    addTearDown(service.close);

    late PublicEventRefreshSummary summary;
    await expectLater(
      service.fetchAndSaveAllEvents(onSummary: (value) => summary = value),
      throwsStateError,
    );
    final result = summary.sources.single;
    expect(result.fetched, 201);
    expect(result.inserted, 180);
    expect(result.duplicates, 20);
    expect(result.unconfirmedRows, 1);
    expect(result.failed, isTrue);
    expect(db.actions, ['start', 'abort']);
  });
}
