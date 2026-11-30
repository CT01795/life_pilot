import 'dart:typed_data';
import 'package:csv/csv.dart';

import 'package:excel/excel.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/event_date_time_parser.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/value_parser.dart';

class ServiceExportExcel {
  ServiceExportExcel();

  Uint8List buildExcelBytes(List<EventItem> events, AppLocalizations loc) {
    final excel = Excel.createExcel();
    final sheet = excel['Sheet1'];

    // Excel 標題列
    final headers = [
      loc.excelColumnHeaderActivityName,
      loc.excelColumnHeaderKeywords,
      loc.excelColumnHeaderCity,
      loc.excelColumnHeaderLocation,
      //loc.excelColumnHeaderFee,
      loc.excelColumnHeaderStartDate,
      loc.excelColumnHeaderStartTime,
      loc.excelColumnHeaderEndDate,
      loc.excelColumnHeaderEndTime,
      loc.excelColumnHeaderDescription,
      loc.excelColumnHeaderSponsor,
      loc.excelColumnHeaderAgeMin,
      loc.excelColumnHeaderAgeMax,
      loc.excelColumnHeaderIsFree,
      loc.excelColumnHeaderPriceMin,
      loc.excelColumnHeaderPriceMax,
      loc.excelColumnHeaderIsOutdoor,
      loc.excelColumnHeaderId,
      loc.excelColumnHeaderMasterUrl,
    ];

    sheet.appendRow(headers.map(_textCell).toList());

    for (final e in events) {
      _appendEventRow(sheet: sheet, event: e, loc: loc);
      for (final sub in e.subEvents) {
        _appendEventRow(sheet: sheet, event: sub, indent: '  └ ', loc: loc);
      }
    }
    return Uint8List.fromList(excel.encode()!);
  }

  void _appendEventRow({
    required Sheet sheet,
    required EventBase event,
    String indent = '',
    required AppLocalizations loc,
  }) {
    final row = [
      _textCell('$indent${event.name}'),
      _textCell(event.type),
      _textCell(event.city),
      _textCell(event.location),
      //_textCell(event.fee),
      _textCell(event.startDate?.formatDateString() ?? ''),
      _textCell(event.startTime?.formatTimeString() ?? ''),
      _textCell(event.endDate?.formatDateString() ?? ''),
      _textCell(event.endTime?.formatTimeString() ?? ''),
      _textCell(event.description),
      _textCell(event.unit),
      _textCell(parseStringValue(event.ageMin)),
      _textCell(parseStringValue(event.ageMax)),
      _textCell(
        event.isFree == null ? '' : (event.isFree! ? loc.free : loc.pay),
      ),
      _textCell(parseStringValue(event.priceMin)),
      _textCell(parseStringValue(event.priceMax)),
      _textCell(
        event.isOutdoor == null
            ? ''
            : (event.isOutdoor! ? loc.outdoor : loc.indoor),
      ),
      _textCell(event.id),
      _textCell(event.masterUrl ?? ''),
    ];
    sheet.appendRow(row);
  }

  TextCellValue _textCell(String value) => TextCellValue(value);

  List<EventItem> parseCsv(
    String csvText,
    AppLocalizations loc, {
    Set<String>? sourceIds,
  }) => _parseRows(
    const CsvToListConverter(
      shouldParseNumbers: false,
    ).convert<String>(csvText),
    loc,
    sourceIds: sourceIds,
  );

  List<EventItem> parseExcel(
    Sheet sheet,
    AppLocalizations loc, {
    Set<String>? sourceIds,
  }) => _parseRows(
    sheet.rows.map((row) => row.map((cell) => cell?.value).toList()),
    loc,
    sourceIds: sourceIds,
  );

  List<EventItem> _parseRows(
    Iterable<List<Object?>> rows,
    AppLocalizations loc, {
    Set<String>? sourceIds,
  }) {
    final input = rows.iterator;
    if (!input.moveNext()) return [];
    final headers = input.current
        .map((cell) => parseStringValue(cell).trim())
        .toList();
    final labels = {
      'name': [loc.excelColumnHeaderActivityName, loc.activityName],
      'type': [loc.excelColumnHeaderKeywords, loc.keywords],
      'city': [loc.excelColumnHeaderCity, loc.city],
      'location': [loc.excelColumnHeaderLocation, loc.location],
      'startDate': [loc.excelColumnHeaderStartDate, loc.startDate],
      'startTime': [loc.excelColumnHeaderStartTime, loc.startTime],
      'endDate': [loc.excelColumnHeaderEndDate, loc.endDate],
      'endTime': [loc.excelColumnHeaderEndTime, loc.endTime],
      'description': [loc.excelColumnHeaderDescription, loc.description],
      'unit': [loc.excelColumnHeaderSponsor, loc.sponsor],
      'ageMin': [loc.excelColumnHeaderAgeMin, loc.ageMin],
      'ageMax': [loc.excelColumnHeaderAgeMax, loc.ageMax],
      'isFree': [loc.excelColumnHeaderIsFree, loc.fee, loc.free],
      'priceMin': [loc.excelColumnHeaderPriceMin, loc.priceMin],
      'priceMax': [loc.excelColumnHeaderPriceMax, loc.priceMax],
      'isOutdoor': [loc.excelColumnHeaderIsOutdoor, loc.outdoor],
      'id': [loc.excelColumnHeaderId],
      'masterUrl': [loc.excelColumnHeaderMasterUrl],
    };
    final columns = <String, int>{};
    final matched = <int>{};
    for (final entry in labels.entries) {
      final index = headers.indexOf(entry.value.first);
      if (index >= 0) {
        columns[entry.key] = index;
        matched.add(index);
      }
    }
    // Accept older translated headers, without matching a column twice.
    for (final entry in labels.entries) {
      if (columns.containsKey(entry.key)) continue;
      for (var i = 0; i < headers.length; i++) {
        if (!matched.contains(i) && entry.value.any(headers[i].contains)) {
          columns[entry.key] = i;
          matched.add(i);
          break;
        }
      }
    }
    if (!columns.containsKey('name')) return [];

    final events = <EventItem>[];
    while (input.moveNext()) {
      final row = input.current;
      String value(String field) {
        final index = columns[field];
        return index == null || index >= row.length
            ? ''
            : parseStringValue(row[index]);
      }

      final name = value('name');
      if (name.trim().isEmpty) continue;
      final id = value('id').trim();
      if (id.isNotEmpty) sourceIds?.add(id);
      final free = value('isFree');
      final outdoor = value('isOutdoor');
      final url = value('masterUrl');
      events.add(
        EventItem(
          id: id.isEmpty ? null : id,
          name: name,
          type: value('type'),
          city: value('city'),
          location: value('location'),
          startDate: tryParseDateTimeValue(value('startDate')),
          startTime: EventDateTimeParser.parseTime(value('startTime')),
          endDate: tryParseDateTimeValue(value('endDate')),
          endTime: EventDateTimeParser.parseTime(value('endTime')),
          description: value('description'),
          unit: value('unit'),
          ageMin: tryParseNumValue(value('ageMin')),
          ageMax: tryParseNumValue(value('ageMax')),
          isFree: free.trim().isEmpty ? null : free.contains(loc.free),
          priceMin: tryParseNumValue(value('priceMin')),
          priceMax: tryParseNumValue(value('priceMax')),
          isOutdoor: outdoor.trim().isEmpty
              ? null
              : outdoor.contains(loc.outdoor),
          masterUrl: url.isEmpty ? null : url,
        ),
      );
    }
    return events;
  }
}
