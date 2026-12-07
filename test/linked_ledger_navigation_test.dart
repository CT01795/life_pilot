import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';

void main() {
  testWidgets('cancel keeps source; returning reports only a write', (
    tester,
  ) async {
    var choose = false;
    final changes = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (home) => TextButton(
              onPressed: () => showDialog<void>(
                context: home,
                builder: (source) => AlertDialog(
                  content: TextButton(
                    onPressed: () async {
                      changes.add(
                        await openLinkedLedgerDetail<String>(
                          context: source,
                          isCurrent: () => source.mounted,
                          findAccount: () async => null,
                          pickAccount: () async => choose ? 'Wallet' : null,
                          buildDetail: (detail, name, markChanged) => Scaffold(
                            appBar: AppBar(
                              title: Text(name),
                              leading: IconButton(
                                tooltip: 'Return without mutation',
                                onPressed: () => Navigator.pop(detail),
                                icon: const Icon(Icons.arrow_back),
                              ),
                            ),
                            body: TextButton(
                              onPressed: markChanged,
                              child: const Text('Save'),
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('Original memory'),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Original memory'));
    await tester.pumpAndSettle();
    expect(changes, [null]);
    expect(find.text('Original memory'), findsOneWidget);

    choose = true;
    await tester.tap(find.text('Original memory'));
    await tester.pumpAndSettle();
    expect(find.text('Wallet'), findsOneWidget);
    await tester.tap(find.byTooltip('Return without mutation'));
    await tester.pumpAndSettle();
    expect(changes, [null, null]);
    expect(find.text('Original memory'), findsOneWidget);

    await tester.tap(find.text('Original memory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(changes, [null, null, 'Wallet']);
    expect(find.text('Original memory'), findsOneWidget);
  });
}
