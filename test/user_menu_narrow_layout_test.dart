import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/auth/model_family_handbook_access.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:provider/provider.dart';

const _account = 'a.very.long.account.name.for.a.narrow.menu@example.test';

class _Auth extends ControllerAuth {
  DataStorageLocation storage = DataStorageLocation.cloud;
  String email = _account;
  bool admin = false;
  @override
  bool get isLoggedIn => true;
  @override
  bool get accountVerificationBlocked => false;
  @override
  String get currentAccount => email;
  @override
  bool get isSysAdmin => admin;
  @override
  bool get canOpenFamilyHandbook => FamilyHandbookAccess.matchesAccount(email);
  @override
  bool get isVendor => false;
  @override
  DataStorageLocation get preferredStorage => storage;
}

void main() {
  for (final offline in [false, true]) {
    for (final owner in [false, true]) {
      testWidgets(
        'handbook menu requires its account (PIN=$offline, owner=$owner)',
        (tester) async {
          final email = owner
              ? FamilyHandbookAccess.account
              : 'other-admin@example.test';
          final auth = _Auth()
            ..email = email
            ..admin = true;
          final view = ModelAuthView(auth);
          addTearDown(view.dispose);
          addTearDown(auth.dispose);
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<ControllerAuth>.value(value: auth),
                ChangeNotifierProvider<ModelAuthView>.value(value: view),
              ],
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: Scaffold(
                  appBar: AppBar(
                    actions: [
                      if (offline)
                        UserMenuButton(
                          offlineAccount: email,
                          offlineLock: () {},
                          offlineFamilyHandbook: () {},
                        )
                      else
                        const UserMenuButton(),
                    ],
                  ),
                ),
              ),
            ),
          );
          final loc = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.byTooltip(loc.userMenuButton));
          await tester.pumpAndSettle();
          expect(
            find.text(familyHandbookTitle),
            owner ? findsOneWidget : findsNothing,
          );
        },
      );
    }
  }

  testWidgets('signed-in device mode shows the local export option', (
    tester,
  ) async {
    final auth = _Auth()..storage = DataStorageLocation.local;
    final view = ModelAuthView(auth);
    addTearDown(() {
      view.dispose();
      auth.dispose();
    });
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ControllerAuth>.value(value: auth),
          ChangeNotifierProvider<ModelAuthView>.value(value: view),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(appBar: AppBar(actions: const [UserMenuButton()])),
        ),
      ),
    );
    await tester.tap(find.byTooltip(loc.userMenuButton));
    await tester.pumpAndSettle();
    expect(
      find.text('${loc.exportExcel} · ${loc.dataStorageLocal}'),
      findsOneWidget,
    );
    expect(find.text(loc.accountMenuDataExport), findsNothing);
  });

  for (final offline in [true, false]) {
    testWidgets(
      'narrow user menu wraps while keeping mode-specific actions (offline=$offline)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(240, 450);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final auth = offline ? null : _Auth();
        final view = auth == null ? null : ModelAuthView(auth);
        addTearDown(() {
          view?.dispose();
          auth?.dispose();
        });
        final button = offline
            ? UserMenuButton(
                offlineAccount: _account,
                offlineLock: () {},
                offlineStorageSettings: () {},
              )
            : MultiProvider(
                providers: [
                  ChangeNotifierProvider<ControllerAuth>.value(value: auth!),
                  ChangeNotifierProvider<ModelAuthView>.value(value: view!),
                ],
                child: const UserMenuButton(),
              );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.6)),
              child: child!,
            ),
            home: Scaffold(appBar: AppBar(actions: [button])),
          ),
        );
        final loc = lookupAppLocalizations(const Locale('en'));
        final menu = tester.widget<PopupMenuButton<String>>(
          find.byType(PopupMenuButton<String>),
        );
        expect(menu.constraints?.maxWidth, 216);
        await tester.tap(find.byTooltip(loc.userMenuButton));
        await tester.pumpAndSettle();
        expect(find.text(_account), findsOneWidget);
        expect(find.text(loc.privacyPolicy), findsOneWidget);
        expect(find.text(loc.termsOfService), findsOneWidget);
        expect(
          find.text(loc.accountSecurity),
          offline ? findsNothing : findsOneWidget,
        );
        expect(
          find.text(loc.offlineLockSwitch),
          offline ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
