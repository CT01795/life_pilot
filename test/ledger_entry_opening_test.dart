import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/controller_ledger_entry_opening.dart';
import 'package:life_pilot/record_statistics/model_ledger_entry_date.dart';

void main() {
  test(
    'opening an entry keeps the original date and prevents a second open',
    () {
      final first = DateTime(2026, 4, 7, 12);
      final second = DateTime(2026, 4, 8, 9);
      final selected = ModelLedgerEntryDate(now: () => first);
      final opening = ControllerLedgerEntryOpening();

      final draftDate = opening.begin(selected.value);
      selected.select(second);
      expect(opening.isOpening, isTrue);
      expect(opening.begin(selected.value), isNull);
      expect(draftDate, first);

      opening.finish();
      expect(opening.isOpening, isFalse);
      expect(opening.begin(selected.value), second);
    },
  );
}
