import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_private_feature_access.dart';
import 'package:life_pilot/auth/widgets_private_feature_settings.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  _Auth({required this.owner});

  final bool owner;
  final enabled = <PrivateFeature>{};
  final writes = <(PrivateFeature, bool)>[];

  @override
  bool get isLoggedIn => true;
  @override
  String get currentAccount => 'user@example.test';
  @override
  PrivateFeatureAccess get privateFeatures => PrivateFeatureAccess(
    canManage: owner,
    stockForAdmins: enabled.contains(PrivateFeature.stock),
    handbookForAdmins: enabled.contains(PrivateFeature.handbook),
  );

  @override
  Future<void> setPrivateFeatureAdminAccess(
    PrivateFeature feature,
    bool enabled,
  ) async {
    writes.add((feature, enabled));
    if (enabled) {
      this.enabled.add(feature);
    } else {
      this.enabled.remove(feature);
    }
    notifyListeners();
  }
}

void main() {
  for (final owner in [false, true]) {
    testWidgets('only owner can see and independently save toggles: $owner', (
      tester,
    ) async {
      final auth = _Auth(owner: owner);
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerAuth>.value(
          value: auth,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: WidgetsPrivateFeatureSettings()),
          ),
        ),
      );
      final switches = find.byType(SwitchListTile);
      if (!owner) {
        expect(switches, findsNothing);
        expect(auth.writes, isEmpty);
        return;
      }
      expect(switches, findsNWidgets(2));
      expect(tester.widget<SwitchListTile>(switches.first).value, isFalse);
      expect(tester.widget<SwitchListTile>(switches.last).value, isFalse);
      await tester.tap(switches.first);
      await tester.pumpAndSettle();
      await tester.tap(switches.last);
      await tester.pumpAndSettle();
      await tester.tap(switches.first);
      await tester.pumpAndSettle();
      expect(auth.writes, [
        (PrivateFeature.stock, true),
        (PrivateFeature.handbook, true),
        (PrivateFeature.stock, false),
      ]);
      expect(tester.widget<SwitchListTile>(switches.first).value, isFalse);
      expect(tester.widget<SwitchListTile>(switches.last).value, isTrue);
    });
  }
}
