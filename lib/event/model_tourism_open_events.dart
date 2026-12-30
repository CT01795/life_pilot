import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:life_pilot/event/model_event_item.dart';
import 'package:uuid/uuid.dart';

/// Dataset 7778 (Traditional Chinese JSON). Never project editorial text,
/// media or nested third-party material from the download into the draft.
class TourismOpenEvents {
  static const feedUrl =
      'https://media.taiwan.net.tw/XMLReleaseAll_public/v2.0/Zh_tw/Event-json.zip';
  static const maxZipBytes = 2 * 1024 * 1024;
  static const _maxJsonBytes = 12 * 1024 * 1024;

  static List<EventItem> decode(List<int> bytes, {required DateTime now}) {
    if (bytes.length > maxZipBytes) {
      throw const FormatException('Tourism event ZIP exceeds size limit');
    }
    final zip = ZipDecoder().decodeBytes(bytes);
    final file = zip.findFile('EventList.json');
    if (zip.length != 1 ||
        file == null ||
        !file.isFile ||
        file.isSymbolicLink ||
        file.size <= 0 ||
        file.size > _maxJsonBytes) {
      throw const FormatException('Invalid tourism event ZIP');
    }
    final content = file.content as List<int>;
    if (content.length != file.size || getCrc32(content) != file.crc32) {
      throw const FormatException('Corrupt tourism event ZIP');
    }
    var json = utf8.decode(content);
    if (json.startsWith('\uFEFF')) json = json.substring(1);
    final root = jsonDecode(json);
    if (root is! Map || root['Events'] is! List) {
      throw const FormatException('Missing tourism event list');
    }
    final today = _taipeiDate(now.toUtc().add(const Duration(hours: 8)));
    final entries = root['Events'] as List;
    final seen = <String>{};
    final events = <EventItem>[];
    for (final item in entries) {
      if (item is! Map || item['EventStatus'] == 'EventCancelled') continue;
      final providerId = _string(item['EventID']);
      final name = _string(item['EventName']);
      final start = _taipeiTimestamp(item['StartDateTime']);
      final end = _taipeiTimestamp(item['EndDateTime']) ?? start;
      if (providerId.isEmpty ||
          name.isEmpty ||
          start == null ||
          end == null ||
          end.isBefore(start) ||
          _taipeiDate(end).isBefore(today) ||
          !seen.add(providerId)) {
        continue;
      }
      final address = item['PostalAddress'];
      final city = address is Map ? _string(address['City']) : '';
      final location = address is Map ? _string(address['StreetAddress']) : '';
      final lat = _coordinate(item['PositionLat'], 90);
      final lng = _coordinate(item['PositionLon'], 180);
      events.add(
        EventItem(
          id: const Uuid().v5(
            'bc6c5ccb-6c76-4e25-bb4e-5b92378533fb',
            providerId,
          ),
          name: name,
          masterUrl: _originalUrl(item['WebsiteURL']),
          startDate: _taipeiDate(start),
          endDate: _taipeiDate(end),
          startTime: TimeOfDay(hour: start.hour, minute: start.minute),
          endTime: TimeOfDay(hour: end.hour, minute: end.minute),
          city: city,
          location: location,
          lat: lat == null || lng == null ? null : lat,
          lng: lat == null || lng == null ? null : lng,
          isFree: switch (item['IsAccessibleForFree']) {
            final bool value => value,
            _ => null,
          },
          source: feedUrl,
        ),
      );
    }
    if (entries.isNotEmpty &&
        events.isEmpty &&
        !entries.any(
          (item) =>
              item is Map && _taipeiTimestamp(item['StartDateTime']) != null,
        )) {
      throw const FormatException('Unrecognized tourism event rows');
    }
    return events;
  }

  static String _string(Object? value) => value is String ? value.trim() : '';

  static DateTime _taipeiDate(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  static DateTime? _taipeiTimestamp(Object? value) {
    final text = _string(value);
    if (text.isEmpty) return null;
    final hasZone = RegExp(
      r'(?:Z|[+-]\d\d:?\d\d)$',
      caseSensitive: false,
    ).hasMatch(text);
    final parsed = DateTime.tryParse(hasZone ? text : '$text+08:00');
    return parsed?.toUtc().add(const Duration(hours: 8));
  }

  static double? _coordinate(Object? value, int bound) =>
      value is num && value.isFinite && value.abs() <= bound
      ? value.toDouble()
      : null;

  static String? _originalUrl(Object? value) {
    final uri = Uri.tryParse(_string(value));
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri.toString();
  }
}
