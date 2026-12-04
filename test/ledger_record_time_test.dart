import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';

void main() {
  test(
    'ledger timestamps compact today and only include the year when needed',
    () async {
      final now = DateTime(2027, 4, 1, 20);
      for (final locale in ['zh', 'en', 'ja', 'ko']) {
        await initializeDateFormatting(locale);
        final today = DateTime(2027, 4, 1, 8, 15);
        final earlier = DateTime(2027, 3, 28, 8, 15);
        final previous = DateTime(2026, 12, 28, 8, 15);
        expect(
          formatLedgerRecordTime(today.toUtc(), locale: locale, now: now),
          DateFormat.Hm(locale).format(today),
        );
        expect(
          formatLedgerRecordTime(earlier, locale: locale, now: now),
          DateFormat.Md(locale).add_Hm().format(earlier),
        );
        expect(
          formatLedgerRecordTime(previous, locale: locale, now: now),
          DateFormat.yMd(locale).add_Hm().format(previous),
        );
        expect(formatLedgerRecordTime(null, locale: locale, now: now), isEmpty);
      }
    },
  );
}
