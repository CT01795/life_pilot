import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets('a failed link lookup retries without opening the picker', (
    tester,
  ) async {
    var reads = 0, picks = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Source event'),
              onPressed: () => openLinkedLedgerDetail<String>(
                context: context,
                isCurrent: () => true,
                findAccount: () async {
                  if (++reads == 1) throw StateError('lookup failed');
                  return 'Linked wallet';
                },
                pickAccount: () async {
                  picks++;
                  return null;
                },
                buildDetail: (_, account, _) => Scaffold(body: Text(account)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Source event'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(picks, 0);
    expect(find.text('Source event'), findsOneWidget);
    expect(find.text('Linked wallet'), findsNothing);
    await tester.tap(
      find.text(lookupAppLocalizations(const Locale('en')).retry),
    );
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(picks, 0);
    expect(find.text('Linked wallet'), findsOneWidget);
  });

  testWidgets('grant revoked during linked account lookup prevents opening', (
    tester,
  ) async {
    var allowed = true;
    final lookup = Completer<String?>();
    Future<String?>? navigation;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                navigation = openLinkedLedgerDetail<String>(
                  context: context,
                  isCurrent: () => allowed,
                  findAccount: () => lookup.future,
                  pickAccount: () async =>
                      fail('revoked grants must not open a picker'),
                  buildDetail: (_, _, _) =>
                      fail('revoked grants must not open details'),
                );
              },
              child: const Text('Link'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Link'));
    allowed = false;
    lookup.complete('Wallet');
    await tester.pumpAndSettle();
    expect(await navigation, isNull);
    expect(find.text('Link'), findsOneWidget);
  });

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
