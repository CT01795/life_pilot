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
      if (this == memories) ...['end_date', 'city'],
      if (isLedger) ...['is_valid', 'category'],
      if (this == accounting) 'main_currency',
      if (isEntry) ...['account_id', 'value', 'primary_category', 'group'],
      if (this == accountingEntry) 'currency',
      if (isQuestion) ...['is_active', 'level'],
      if (this == social) ...['category', 'scene'],
      if (isQuestion && this != social) ...['question_group', 'group'],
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
    required int bestChoice,
  }) {
    final data = <String, Object?>{...fields};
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
