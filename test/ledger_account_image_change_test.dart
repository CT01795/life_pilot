import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';

void main() {
  test('switching accounts while the picker is open does not save', () async {
    var current = true;
    final chosen = Completer<XFile?>();
    final result = runLedgerAccountImageChange(
      isCurrent: () => current,
      pick: () => chosen.future,
      save: (_) async => fail('must not save to the former account'),
    );
    current = false;
    chosen.complete(XFile('ignored.png'));
    expect(await result, isFalse);
  });

  test(
    'cancel skips writes and a write failure is not treated as success',
    () async {
      expect(
        await runLedgerAccountImageChange(
          isCurrent: () => true,
          pick: () async => null,
          save: (_) async => fail('cancel does not write'),
        ),
        isFalse,
      );
      await expectLater(
        runLedgerAccountImageChange(
          isCurrent: () => true,
          pick: () async => XFile('picked.png'),
          save: (_) async => throw StateError('write failed'),
        ),
        throwsStateError,
      );
    },
  );
}
