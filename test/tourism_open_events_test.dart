import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/event_http_requester.dart';
import 'package:life_pilot/event/model_tourism_open_events.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

List<int> makeZip(Object json, {String name = 'EventList.json'}) {
  final body = utf8.encode(jsonEncode(json));
  return ZipEncoder().encode(
    Archive()..addFile(ArchiveFile(name, body.length, body)),
  )!;
}

void main() {
  final now = DateTime.utc(2030, 1, 31, 17);
  const original = {
    'EventID': 'synthetic-one',
    'EventName': 'Synthetic tour',
    'StartDateTime': '2030-01-31T16:30:00Z',
    'EndDateTime': '2030-02-02T10:00:00+08:00',
    'WebsiteURL': 'https://example.test/original?event=1',
    'Description': 'Do not stage',
    'Images': [
      {'URL': 'https://example.test/cover.png'},
    ],
    'SubEvents': [
      {'EventName': 'Do not stage'},
    ],
    'PostalAddress': {'City': '臺北市', 'StreetAddress': '測試路 1 號'},
    'PositionLat': 25.0,
    'PositionLon': 121.0,
    'IsAccessibleForFree': true,
  };

  test('official ZIP maps facts, Taipei dates and the original page only', () {
    final rows = TourismOpenEvents.decode(
      makeZip({
        'Events': [
          original,
          original,
          {...original, 'EventID': 'cancel', 'EventStatus': 'EventCancelled'},
          {
            ...original,
            'EventID': 'past',
            'StartDateTime': '2030-01-29T08:00:00+08:00',
            'EndDateTime': '2030-01-30T08:00:00+08:00',
          },
          {...original, 'EventID': 'broken', 'StartDateTime': 'not a date'},
        ],
      }),
      now: now,
    );
    final row = rows.single;
    expect(row.startDate, DateTime.utc(2030, 2, 1));
    expect(row.startTime!.hour, 0);
    expect(row.startTime!.minute, 30);
    expect(row.endDate, DateTime.utc(2030, 2, 2));
    expect(row.city, '臺北市');
    expect(row.location, '測試路 1 號');
    expect(row.masterUrl, original['WebsiteURL']);
    expect(row.source, TourismOpenEvents.feedUrl);
    expect(row.masterGraphUrl, isNull);
    expect(row.description, isEmpty);
    expect(row.subEvents, isEmpty);
    expect(row.isApproved, isFalse);
    final edited = TourismOpenEvents.decode(
      makeZip({
        'Events': [
          {...original, 'EventName': 'Renamed'},
        ],
      }),
      now: now,
    ).single;
    expect(edited.id, row.id);
  });

  test('wrong archive or changed JSON shape is a failure, not no events', () {
    expect(
      () => TourismOpenEvents.decode(
        makeZip({'Events': []}, name: 'other.json'),
        now: now,
      ),
      throwsFormatException,
    );
    expect(
      () => TourismOpenEvents.decode(makeZip({'other': []}), now: now),
      throwsFormatException,
    );
    expect(
      TourismOpenEvents.decode(makeZip({'Events': []}), now: now),
      isEmpty,
    );
  });

  test('invalid original link does not become a download or image link', () {
    final rows = TourismOpenEvents.decode(
      makeZip({
        'Events': [
          {...original, 'WebsiteURL': 'javascript:test'},
        ],
      }),
      now: now,
    );
    expect(rows.single.masterUrl, isNull);
  });

  test(
    'bounded download rejects excess bytes and never follows redirects',
    () async {
      final requester = EventHttpRequester(
        client: MockClient((request) async {
          expect(request.followRedirects, isFalse);
          return http.Response.bytes([1, 2, 3], 200);
        }),
      );
      addTearDown(requester.close);
      await expectLater(
        requester.getBounded(Uri.parse(TourismOpenEvents.feedUrl), maxBytes: 2),
        throwsFormatException,
      );
    },
  );
}
