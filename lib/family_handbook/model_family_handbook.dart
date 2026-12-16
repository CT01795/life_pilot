const familyHandbookTitle = 'Mina手冊';
const familyHandbookPurpose = '用途：個人長期紀錄、家事律師諮詢及必要時提供法院參考。';
const familyHandbookNotice =
    '本手冊僅用於整理事實與資料，不認定任何事件構成虐待、傷害或不適任親職。'
    '請真實、客觀、完整記錄，將觀察與推測分開，不誘導孩子取證。'
    '會面、過夜與親權等安排，請由律師依證據與個案情況評估，並由法院依子女最佳利益判斷。';

enum FamilyFieldKind { text, notes, date, check }

class FamilyField {
  const FamilyField(this.id, this.label, {this.kind = FamilyFieldKind.text});
  final String id, label;
  final FamilyFieldKind kind;
}

class FamilyFieldGroup {
  const FamilyFieldGroup(this.title, this.fields);
  final String title;
  final List<FamilyField> fields;
}

class FamilySection {
  const FamilySection(this.number, this.title, [this.guidance = '']);
  final int number;
  final String title, guidance;
  String get label => number == 0 ? title : '$number｜$title';
}

class FamilyTemplate {
  const FamilyTemplate(this.id, this.section, this.title, this.groups);
  final String id, title;
  final int section;
  final List<FamilyFieldGroup> groups;
}

class FamilyRecord {
  FamilyRecord({
    required this.id,
    required this.templateId,
    required this.recordDate,
    this.recordMinute,
    this.dateUncertain = false,
    required this.createdAt,
    required this.updatedAt,
    required Map<String, String> values,
  }) : values = Map.unmodifiable(values);

  final String id, templateId;
  final DateTime recordDate;
  final int? recordMinute;
  final bool dateUncertain;
  final DateTime createdAt, updatedAt;
  final Map<String, String> values;

  Map<String, Object> toJson() => {
    'id': id,
    'template': templateId,
    'recordDate': familyDateKey(recordDate),
    'recordMinute': ?recordMinute,
    'dateUncertain': dateUncertain,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'values': values,
  };

  factory FamilyRecord.fromJson(Map<String, dynamic> map) => FamilyRecord(
    id: map['id'] as String,
    templateId: map['template'] as String,
    recordDate: DateTime.parse(map['recordDate'] as String),
    recordMinute: map['recordMinute'] as int?,
    dateUncertain: map['dateUncertain'] == true,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    values: Map<String, String>.from(map['values'] as Map),
  );
}

/// Only the template and scheduling metadata; no user-entered text or names.
typedef FamilyRecordIndex = ({
  String id,
  String templateId,
  DateTime recordDate,
  int? recordMinute,
  bool dateUncertain,
  DateTime createdAt,
  DateTime updatedAt,
  String version,
});

int compareFamilyRecords(FamilyRecordIndex left, FamilyRecordIndex right) {
  final order = compareFamilyEventTime(
    left.recordDate,
    left.recordMinute,
    right.recordDate,
    right.recordMinute,
  );
  if (order != 0) return order;
  final created = right.createdAt.compareTo(left.createdAt);
  return created != 0 ? created : left.id.compareTo(right.id);
}

int compareFamilyEventTime(
  DateTime left,
  int? leftMinute,
  DateTime right,
  int? rightMinute,
) {
  final year = right.year.compareTo(left.year);
  if (year != 0) return year;
  final month = right.month.compareTo(left.month);
  if (month != 0) return month;
  final day = right.day.compareTo(left.day);
  return day != 0 ? day : (rightMinute ?? -1).compareTo(leftMinute ?? -1);
}

String familyTimeLabel(int? minutes) {
  if (minutes == null) return '';
  final hour = (minutes ~/ 60).toString().padLeft(2, '0');
  final minute = (minutes % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}

String familyEventLabel(DateTime date, int? minute) => minute == null
    ? familyDateKey(date)
    : '${familyDateKey(date)} ${familyTimeLabel(minute)}';

String familyDateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

final _familyDateInput = RegExp(r'^([0-9]{4})([-/]?)([0-9]{2})\2([0-9]{2})$');
const familyDateInputHint = 'yyyy/MM/dd、yyyy-MM-dd 或 yyyyMMdd';
const familyDateInputError = '請輸入有效的日期（$familyDateInputHint）';

/// Parses a civil date without accepting DateTime's overflow normalization.
DateTime? parseFamilyDateInput(String text) {
  final match = _familyDateInput.firstMatch(text.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(3)!);
  final day = int.parse(match.group(4)!);
  if (year < 1900 || year > 2200) return null;
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}

enum FamilyHandbookStorageStatus {
  checking,
  available,
  cloudSignInRequired,
  readFailed,
}
