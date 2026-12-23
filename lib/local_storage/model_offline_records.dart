import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/value_parser.dart';

/// Account data needed to pick and open a local ledger from an event.
class OfflineLinkedLedgerAccount {
  const OfflineLinkedLedgerAccount._({
    required this.id,
    required this.name,
    required this.category,
    required this.currency,
  });

  factory OfflineLinkedLedgerAccount.fromRow(Map<String, dynamic> row) =>
      OfflineLinkedLedgerAccount._(
        id: parseStringValue(row['id']),
        name: parseStringValue(row['account']),
        category: parseStringValue(row['category']),
        currency: parseOptionalStringValue(row['main_currency']),
      );

  final String id, name, category;
  final String? currency;

  // The existing workspace detail also handles rows from the account overview.
  Map<String, dynamic> toWorkspaceParent() => {
    'id': id,
    'account': name,
    'category': category,
    if (currency != null) 'main_currency': currency,
  };
}

enum OfflineRecordKind {
  calendar(TableNames.calendarEvents, 'name', 'start_date'),
  memories(TableNames.memoryTrace, 'name', 'start_date'),
  accounting(TableNames.accountingAccount, 'account'),
  points(TableNames.pointRecordAccount, 'account'),
  accountingEntry(TableNames.accountingDetail, 'description', 'date'),
  pointsEntry(TableNames.pointRecordDetail, 'description', 'date');

  const OfflineRecordKind(this.resource, this.title, [this.date]);
  final String resource;
  final String title;
  final String? date;
  static final byResource = {for (final kind in values) kind.resource: kind};
  bool get isEvent => this == calendar || this == memories;
  bool get isLedger => this == accounting || this == points;
  bool get isEntry => this == accountingEntry || this == pointsEntry;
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
      if (this == memories) ...[
        'end_date',
        'start_time',
        'end_time',
        'city',
        'country',
        'location',
        'account',
        'type',
        'unit',
        'master_url',
        'map_lat',
        'map_lng',
        'is_free',
        'is_outdoor',
        'price_min',
        'price_max',
        'age_min',
        'age_max',
      ],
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
      if (this == memories) ...{
        if (data['description'] case final String text)
          'description': String.fromCharCodes(text.runes.take(240)),
        if (data['thumbnail_base64'] case final String thumbnail
            when thumbnail.isNotEmpty && thumbnail.length <= 65536)
          'master_graph_url': thumbnail
        else if (data['master_graph_url'] case final String url
            when url.length <= 2048 &&
                (url.startsWith('https://') || url.startsWith('http://')))
          'master_graph_url': url
        else if (data['master_graph_url'] case final String image
            when image.trim().isNotEmpty)
          'offline_image_omitted': true,
      },
      for (final field in fields)
        if (data[field] is String || data[field] is num || data[field] is bool)
          field: data[field],
    };
  }
}
