import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/auth/page_login.dart';
import 'package:life_pilot/auth/page_register.dart';
import 'package:life_pilot/auth/widgets_vendor_recruitment_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'login and register share a read-only sample and preserve email',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 650));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = ControllerAuth();
      final view = ModelAuthView(auth);
      final locale = ProviderLocale(locale: const Locale('en'));
      addTearDown(() {
        view.dispose();
        auth.dispose();
        locale.dispose();
      });
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: view),
            ChangeNotifierProvider.value(value: locale),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer<ModelAuthView>(
              builder: (_, view, _) => view.currentPage == AuthPage.register
                  ? const PageRegister()
                  : const PageLogin(),
            ),
          ),
        ),
      );
      final card = find.byType(VendorRecruitmentCard);
      final sample = find.text(loc.vendorListingExampleAction);
      final create = find.text(loc.vendorCreateAccountAction);
      Future<void> openSample() async {
        await tester.ensureVisible(sample);
        await tester.tap(sample);
        await tester.pumpAndSettle();
        expect(find.text(loc.vendorExampleSave), findsOneWidget);
        expect(find.text(loc.addToCalendarHint), findsOneWidget);
        expect(find.text(loc.vendorExampleOriginalSite), findsOneWidget);
        expect(find.text(loc.vendorExampleNotice), findsOneWidget);
        final dialog = find.byType(AlertDialog);
        expect(
          find.descendant(of: dialog, matching: find.byType(TextButton)),
          findsOneWidget,
        );
        await tester.tap(find.text(loc.close));
        await tester.pumpAndSettle();
      }

      expect(card, findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'organizer@example.test',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await openSample();
      expect(view.currentPage, isNot(AuthPage.register));
      await tester.ensureVisible(create);
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(view.registrationAccountType, 'vendor');
      expect(view.currentPage, AuthPage.register);
      expect(card, findsOneWidget);
      expect(find.text('organizer@example.test'), findsOneWidget);
      expect(find.text(loc.vendorRecruitmentAfterApproval), findsOneWidget);
      expect(find.text(loc.vendorRecruitmentReview), findsOneWidget);
      await openSample();
      expect(view.currentPage, AuthPage.register);
    },
  );
}
