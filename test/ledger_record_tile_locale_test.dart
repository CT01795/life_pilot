import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';

void main() {
  testWidgets('ledger rows use the app locale and keep their precision', (
    tester,
  ) async {
    final previous = Intl.defaultLocale;
    Intl.defaultLocale = 'de_DE';
    addTearDown(() => Intl.defaultLocale = previous);
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Column(
            children: [
              WidgetsLedgerRecordTile(
                description: 'Accounting',
                date: null,
                primaryCategory: 'food',
                value: 1234.5678,
                currency: 'TWD',
                points: false,
              ),
              WidgetsLedgerRecordTile(
                description: 'Points',
                date: null,
                primaryCategory: 'food',
                value: 1234,
                points: true,
              ),
              WidgetsLedgerRecordTile(
                description: 'Zero points',
                date: null,
                primaryCategory: 'food',
                value: 0,
                points: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('+1,234.5678 TWD'), findsOneWidget);
    expect(find.text('+1,234'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });
}
