import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';

void main() {
  for (final time in [false, true]) {
    testWidgets(
      'ledger date control discards a picker after the account changes (time=$time)',
      (tester) async {
        final account = ValueNotifier('first');
        addTearDown(account.dispose);
        final navigator = GlobalKey<NavigatorState>();
        var changes = 0;
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WidgetsRecordDateTimePicker(
                value: DateTime(2026, 10, 7, 14, 30),
                onChanged: (_) => changes++,
                captureScope: () {
                  final selected = account.value;
                  return (
                    changes: account,
                    isCurrent: () => account.value == selected,
                  );
                },
              ),
            ),
          ),
        );
        await tester.tap(
          find.byIcon(time ? Icons.access_time : Icons.calendar_today_outlined),
        );
        await tester.pumpAndSettle();
        final picker = find.byType(
          time ? TimePickerDialog : DatePickerDialog,
          skipOffstage: false,
        );
        expect(picker, findsOneWidget);
        navigator.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Sign in')),
          ),
        );
        await tester.pumpAndSettle();
        account.value = 'second';
        await tester.pumpAndSettle();
        expect(picker, findsNothing);
        expect(find.text('Sign in'), findsOneWidget);
        expect(changes, 0);
      },
    );
  }

  testWidgets('record date and time controls fit compact screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WidgetsRecordDateTimePicker(
            value: DateTime(2026, 10, 7, 14, 30),
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
    expect(find.byIcon(Icons.access_time), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
