import 'dart:convert';
import 'dart:typed_data';
import 'package:uuid/uuid.dart';

import 'model_family_handbook.dart';
import 'model_family_templates.dart';

enum FamilyExportFormat { html, json }

({String filename, Uint8List bytes}) buildFamilyExport(
  Iterable<FamilyRecord> entries,
  FamilyExportFormat format,
) {
  final records = entries.toList()
    ..sort((a, b) {
      final order = compareFamilyEventTime(
        a.recordDate,
        a.recordMinute,
        b.recordDate,
        b.recordMinute,
      );
      if (order != 0) return order;
      final created = b.createdAt.compareTo(a.createdAt);
      return created != 0 ? created : a.id.compareTo(b.id);
    });
  String escape(String value) =>
      const HtmlEscape(HtmlEscapeMode.element).convert(value);
  String timestamp(DateTime value) =>
      value.toLocal().toIso8601String().replaceFirst('T', ' ').split('.').first;
  final String body;
  switch (format) {
    case FamilyExportFormat.json:
      body = const JsonEncoder.withIndent('  ').convert({
        'schema': 1,
        'title': familyHandbookTitle,
        'notice': familyHandbookNotice,
        'records': [for (final record in records) record.toJson()],
      });
    case FamilyExportFormat.html:
      final out = StringBuffer('''<!doctype html><html lang="zh-Hant"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>$familyHandbookTitle</title><style>
body{max-width:55rem;margin:2rem auto;padding:0 1rem;font:16px/1.6 system-ui;color:#1c2430}
h1,h2,h3{break-after:avoid}section{border-top:1px solid #999;margin-top:2rem}
dd{white-space:pre-wrap;overflow-wrap:anywhere} dt{font-weight:bold} aside,footer{color:#444}
</style></head><body><h1>$familyHandbookTitle</h1><p>$familyHandbookPurpose</p>
<aside>含私人資料，請妥善保存。事件日期、建立與更新時間分開列示；此文件不是防竄改的證據證明。</aside>''');
      for (final section in familySections) {
        final included = records.where(
          (row) =>
              familyTemplatesById[row.templateId]?.section == section.number,
        );
        if (included.isEmpty) continue;
        out.write('<section><h2>${escape(section.label)}</h2>');
        for (final row in included) {
          final template = familyTemplatesById[row.templateId]!;
          out.write(
            '<article><h3>${escape(template.title)}</h3>'
            '<p>事件日期與時間：${familyEventLabel(row.recordDate, row.recordMinute)}${row.dateUncertain ? '（實際日期不確定）' : ''}'
            '<br>建立時間：${timestamp(row.createdAt)}<br>更新時間：${timestamp(row.updatedAt)}</p>',
          );
          for (final group in template.groups) {
            final filled = group.fields.where(
              (field) => (row.values[field.id] ?? '').isNotEmpty,
            );
            if (filled.isEmpty) continue;
            out.write('<h4>${escape(group.title)}</h4><dl>');
            for (final field in filled) {
              final value = field.kind == FamilyFieldKind.check
                  ? '已勾選'
                  : row.values[field.id]!;
              out.write(
                '<dt>${escape(field.label)}</dt><dd>${escape(value)}</dd>',
              );
            }
            out.write('</dl>');
          }
          out.write('</article>');
        }
        out.write('</section>');
      }
      out.write(
        '<footer><p>${escape(familyHandbookNotice)}</p></footer></body></html>',
      );
      body = out.toString();
  }
  return (
    filename:
        '${familyHandbookTitle}_${familyDateKey(DateTime.now())}_${const Uuid().v4().substring(0, 8)}.${format.name}',
    bytes: Uint8List.fromList(utf8.encode(body)),
  );
}
