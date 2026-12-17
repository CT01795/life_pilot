import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

void main() {
  for (final pickTime in [false, true]) {
    testWidgets(
      'expired scope closes the ${pickTime ? 'time' : 'date'} picker only with its editor',
      (tester) async {
        final active = ValueNotifier(true);
        addTearDown(active.dispose);
        final navigator = GlobalKey<NavigatorState>();
        var returned = false;
        Object? selection;
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            home: Scaffold(
              body: TextButton(
                onPressed: () => navigator.currentState!.push<void>(
                  MaterialPageRoute(
                    builder: (_) => WidgetsRouteScope(
                      changes: active,
                      isCurrent: () => active.value,
                      child: Scaffold(
                        body: Builder(
                          builder: (context) => TextButton(
                            onPressed: () async {
                              selection = pickTime
                                  ? await showScopedTimePicker(
                                      context: context,
                                      initialTime: const TimeOfDay(
                                        hour: 12,
                                        minute: 0,
                                      ),
                                    )
                                  : await showScopedDatePicker(
                                      context: context,
                                      initialDate: DateTime(2026, 4, 7),
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(2100),
                                    );
                              returned = true;
                            },
                            child: const Text('Open picker'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open editor'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open picker'));
        await tester.pumpAndSettle();
        final picker = find.byType(
          pickTime ? TimePickerDialog : DatePickerDialog,
          skipOffstage: false,
        );
        expect(picker, findsOneWidget);
        navigator.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Sign in again')),
          ),
        );
        await tester.pumpAndSettle();
        active.value = false;
        await tester.pumpAndSettle();
        expect(picker, findsNothing);
        expect(find.text('Open picker', skipOffstage: false), findsNothing);
        expect(find.text('Sign in again'), findsOneWidget);
        expect(returned, isTrue);
        expect(selection, isNull);
      },
    );
  }
}
