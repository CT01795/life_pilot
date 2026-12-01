import 'package:life_pilot/utils/const.dart';

enum OfflineRecordKind {
  calendar(TableNames.calendarEvents, 'name', 'start_date'),
  memories(TableNames.memoryTrace, 'name', 'start_date'),
  accounting(TableNames.accountingAccount, 'account'),
  points(TableNames.pointRecordAccount, 'account'),
  accountingEntry(TableNames.accountingDetail, 'description', 'date'),
  pointsEntry(TableNames.pointRecordDetail, 'description', 'date'),
  grammar('game_grammar', 'question'),
  sentence('game_sentence', 'question'),
  translation('game_translation', 'question'),
  social(TableNames.gameSocialScenarios, 'title');

  const OfflineRecordKind(this.resource, this.title, [this.date]);
  final String resource;
  final String title;
  final String? date;
  static final byResource = {for (final kind in values) kind.resource: kind};
  bool get isEvent => this == calendar || this == memories;
  bool get isLedger => this == accounting || this == points;
  bool get isEntry => this == accountingEntry || this == pointsEntry;
  bool get isQuestion => !isEvent && !isLedger && !isEntry;
  bool get needsCurrency => this == accounting || this == accountingEntry;

  OfflineRecordKind? get parent => switch (this) {
    accountingEntry => accounting,
    pointsEntry => points,
    _ => null,
  };

  OfflineRecordKind? get child => switch (this) {
    accounting => accountingEntry,
    points => pointsEntry,
    _ => null,
  };

  Map<String, Object?> preview(String id, Map data) {
    final fields = [
      title,
      ?date,
      if (isEvent) 'is_completed',
      if (isLedger) 'is_valid',
      if (this == accounting) 'main_currency',
      if (isEntry) ...['account_id', 'value'],
      if (this == accountingEntry) 'currency',
    ];
    return {
      'id': id,
      for (final field in fields)
        if (data[field] is String || data[field] is num || data[field] is bool)
          field: data[field],
    };
  }
}

/// Converts form values to the same local row shape used online.
abstract final class OfflineRecordDraft {
  static Map<String, Object?> encode(
    OfflineRecordKind kind,
    Map<String, Object?> fields, {
    required Map<String, dynamic>? previous,
    required bool completed,
    required int bestChoice,
    required DateTime now,
  }) {
    final data = <String, Object?>{...fields};
    if (kind.isEvent) {
      final start = fields['start_date'] as String?;
      final end = fields['end_date'] as String?;
      final startTime = fields['start_time'] as String?;
      final endTime = fields['end_time'] as String?;
      final sameDay = start != null && (end ?? start) == start;
      if ((start != null && end != null && end.compareTo(start) < 0) ||
          (sameDay &&
              startTime != null &&
              endTime != null &&
              endTime.compareTo(startTime) < 0)) {
        throw const FormatException('offline_event_date_order');
      }
      data['is_completed'] = completed;
    }
    if (kind.isEntry) {
      final date = DateTime.parse(data['date'] as String);
      final time =
          DateTime.tryParse('${previous?['date'] ?? ''}')?.toLocal() ??
          now.toLocal();
      data['date'] = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
        time.second,
      ).toUtc().toIso8601String();
    }
    if (kind == OfflineRecordKind.social) {
      final choices =
          (previous?['choices'] as List?)?.whereType<Map>().toList() ?? [];
      data['choices'] = [
        for (var i = 0; i < 3; i++)
          {
            'option_text': data.remove('option_$i'),
            'is_best': i == bestChoice,
            'score': i == bestChoice
                ? 10
                : (i < choices.length && choices[i]['is_best'] != true
                      ? choices[i]['score'] ?? 0
                      : 0),
            'feedback': i < choices.length ? choices[i]['feedback'] ?? '' : '',
          },
      ];
    }
    return data;
  }
}
