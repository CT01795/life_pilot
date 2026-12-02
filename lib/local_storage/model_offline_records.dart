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
  static final byResource = {
    for (final kind in values)
      if (!kind.isQuestion) kind.resource: kind,
  };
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
      if (isEntry) ...[
        'account_id',
        'value',
        'primary_category',
        'group',
        'event_id',
      ],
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
