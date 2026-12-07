import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

void main() {
  for (final reason in ['locked', 'expired']) {
    testWidgets(
      '$reason removes loaded detail without closing the newer dialog',
      (tester) async {
        final scope = ValueNotifier<String>('current');
        addTearDown(scope.dispose);
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            home: const Scaffold(body: Text('Home')),
          ),
        );
        final state = navigator.currentState!;
        final detail = state.push<void>(
          DialogRoute(
            context: state.context,
            builder: (_) => WidgetsRouteScope(
              changes: scope,
              isCurrent: () => scope.value == 'current',
              child: const AlertDialog(
                content: Text('Protected memory detail'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Protected memory detail'), findsOneWidget);
        state.push<void>(
          DialogRoute(
            context: state.context,
            builder: (_) => const AlertDialog(content: Text('Sign in')),
          ),
        );
        await tester.pumpAndSettle();
        scope.value = reason;
        await tester.pumpAndSettle();
        await detail;
        expect(
          find.text('Protected memory detail', skipOffstage: false),
          findsNothing,
        );
        expect(find.text('Sign in'), findsOneWidget);
        state.pop();
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
      },
    );
  }
}
