import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  String owner = 'first@example.test';
  bool signedIn = true;
  @override
  bool get isLoggedIn => signedIn;
  DataStorageLocation storage = DataStorageLocation.cloud;
  @override
  String get currentAccount => owner;
  @override
  DataStorageLocation get preferredStorage => storage;
  @override
  bool get accountVerificationBlocked => false;
}

void main() {
  test('settings parent survives its own storage change, not sign-out', () {
    final auth = _Auth();
    addTearDown(auth.dispose);
    final settings = captureSignedInAccountRouteScope(auth);
    final confirmation = capturePersonalDataRouteScope(auth);
    auth.storage = DataStorageLocation.local;
    expect(settings.isCurrent(), isTrue);
    expect(confirmation.isCurrent(), isFalse);
    auth.signedIn = false;
    expect(settings.isCurrent(), isFalse);
  });
  for (final changeAccount in [false, true]) {
    testWidgets(
      'ledger route closes on ${changeAccount ? 'account' : 'storage'} change',
      (tester) async {
        final auth = _Auth();
        addTearDown(auth.dispose);
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          ChangeNotifierProvider<ControllerAuth>.value(
            value: auth,
            child: MaterialApp(
              navigatorKey: navigator,
              home: const Scaffold(body: Text('Home')),
            ),
          ),
        );
        final state = navigator.currentState!;
        final details = state.push<void>(
          MaterialPageRoute(
            builder: (_) => const WidgetsPersonalDataRouteScope(
              child: Scaffold(body: Text('Private ledger account')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Private ledger account'), findsOneWidget);
        if (changeAccount) {
          auth.owner = 'second@example.test';
        } else {
          auth.storage = DataStorageLocation.local;
        }
        auth.notifyListeners();
        await tester.pumpAndSettle();
        await details;
        expect(
          find.text('Private ledger account', skipOffstage: false),
          findsNothing,
        );
        expect(find.text('Home'), findsOneWidget);
      },
    );
  }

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
