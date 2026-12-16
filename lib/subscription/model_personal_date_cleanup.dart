import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/value_parser.dart';

typedef PersonalCleanupRow = ({
  String resource,
  String id,
  Map<String, Object?> data,
  String version,
});

enum PersonalCleanupModule {
  calendar([TableNames.calendarEvents]),
  memories([TableNames.memoryTrace]),
  games([
    TableNames.gameUser,
    TableNames.gameGrammarUser,
    TableNames.gameSentenceUser,
    TableNames.gameSpeakingUser,
    TableNames.gameSocialUser,
    TableNames.gameTranslationUser,
    TableNames.gameWordSearchUser,
  ]),
  accounting([TableNames.accountingDetail]),
  points([TableNames.pointRecordDetail]);

  const PersonalCleanupModule(this.resources);
  final List<String> resources;
}

final class PersonalDateCleanupPreviewChanged implements Exception {
  const PersonalDateCleanupPreviewChanged();
}

final class PersonalDateCleanupPreview {
  const PersonalDateCleanupPreview(
    this.token,
    this.reclaimed,
    this.monthly, {
    this.calendarIds = const [],
    this.changedModules,
  });

  factory PersonalDateCleanupPreview.fromJson(Map json) {
    final token = json['token'];
    final reclaimed = json['reclaimed'];
    final monthly = json['monthly'];
    if (token is! String ||
        token.isEmpty ||
        reclaimed is! int ||
        reclaimed < 0 ||
        monthly is! int ||
        monthly < 0) {
      throw const FormatException('Invalid date cleanup preview');
    }
    return PersonalDateCleanupPreview(
      token,
      reclaimed,
      monthly,
      changedModules: switch (json['changed_modules']) {
        final List names => Set.unmodifiable(
          PersonalCleanupModule.values.where(
            (module) => names.contains(module.name),
          ),
        ),
        _ => null,
      },
      calendarIds: [
        for (final id in (json['calendar_ids'] as List? ?? const []))
          if (id is String) id,
      ],
    );
  }

  final String token;
  final int reclaimed;
  final int monthly;
  final List<String> calendarIds;

  /// Null means the server predates module-level results.
  final Set<PersonalCleanupModule>? changedModules;
  bool get hasChanges => reclaimed > 0 || monthly > 0;
}

/// Operates on personal records only. Monthly rollups remain ordinary reserved
/// entries, so the existing history, statistics and transfer read paths see them.
final class PersonalDateCleanupPlan {
  const PersonalDateCleanupPlan._(this.preview, this.remove, this.replace);

  static const archiveGroup = '__life_pilot_monthly_archive_v1__';

  final PersonalDateCleanupPreview preview;
  final List<PersonalCleanupRow> remove;
  final List<({PersonalCleanupRow row, Map<String, Object?> data})> replace;

  factory PersonalDateCleanupPlan.build(
    DateTime cutoff,
    Iterable<PersonalCleanupRow> rows,
    Set<PersonalCleanupModule> modules,
  ) {
    if (modules.isEmpty) throw ArgumentError('Select cleanup modules');
    final resources = modules.expand((module) => module.resources).toSet();
    final before = DateTime(cutoff.year, cutoff.month, cutoff.day);
    final deletions = <PersonalCleanupRow>[];
    final groups =
        <(String, String, Object?, DateTime), List<PersonalCleanupRow>>{};
    bool archived(PersonalCleanupRow row) =>
        row.data['primary_category'] == 'reserved' &&
        row.data['group'] == archiveGroup;
    for (final row in rows) {
      if (!resources.contains(row.resource)) continue;
      final isLedger =
          row.resource == TableNames.accountingDetail ||
          row.resource == TableNames.pointRecordDetail;
      final isEvent =
          row.resource == TableNames.calendarEvents ||
          row.resource == TableNames.memoryTrace;
      final data = row.data;
      final rawDate = isLedger
          ? data['date']
          : isEvent
          ? parseOptionalStringValue(data['end_date']) ?? data['start_date']
          : data['created_at'];
      final date = tryParseDateTimeValue(rawDate, toLocal: true);
      if (date == null || !date.isBefore(before)) continue;
      if (!isLedger) {
        deletions.add(row);
        continue;
      }
      final account = parseOptionalStringValue(data['account_id']);
      final type = row.resource == TableNames.accountingDetail
          ? 'balance'
          : 'points';
      final value = tryParseNumValue(data['value']);
      if (account == null ||
          data['type'] != type ||
          value == null ||
          !value.isFinite ||
          (data['primary_category'] == 'reserved' && !archived(row))) {
        continue;
      }
      (groups[(
                row.resource,
                account,
                data['currency'],
                DateTime(date.year, date.month),
              )] ??=
              [])
          .add(row);
    }
    final replacements =
        <({PersonalCleanupRow row, Map<String, Object?> data})>[];
    for (final entry in groups.entries) {
      final members = entry.value;
      if (members.every(archived)) continue;
      members.sort((a, b) {
        if (archived(a) != archived(b)) return archived(a) ? -1 : 1;
        return a.id.compareTo(b.id);
      });
      final first = members.first;
      final month = entry.key.$4;
      final value = members.fold<num>(
        0,
        (total, row) => total + tryParseNumValue(row.data['value'])!,
      );
      if (!value.isFinite) throw const FormatException('Invalid monthly total');
      replacements.add((
        row: first,
        data: {
          ...first.data,
          'date': month.toUtc().toIso8601String(),
          'description':
              '${month.year}-${month.month.toString().padLeft(2, '0')}',
          'primary_category': 'reserved',
          'group': archiveGroup,
          'value': value,
          'event_id': null,
        },
      ));
      deletions.addAll(members.skip(1));
    }
    final keys = [
      for (final row in [
        ...deletions,
        ...replacements.map((entry) => entry.row),
      ])
        jsonEncode([row.resource, row.id, row.version]),
    ]..sort();
    return PersonalDateCleanupPlan._(
      PersonalDateCleanupPreview(
        sha256
            .convert(
              utf8.encode(
                jsonEncode([
                  before.toIso8601String(),
                  modules.map((module) => module.name).toList()..sort(),
                  keys,
                ]),
              ),
            )
            .toString(),
        deletions.length,
        replacements.length,
      ),
      deletions,
      replacements,
    );
  }
}
