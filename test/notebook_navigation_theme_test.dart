import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/apps/controller_appearance.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/auth/page_auth_check.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/page_selector_dropdown.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/theme.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_notebook_action_bar.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  double contrast(Color ink, Color surface) {
    final a = ink.computeLuminance() + .05;
    final b = surface.computeLuminance() + .05;
    return a > b ? a / b : b / a;
  }

  test('light notebook uses visibly warmer paper rather than white', () {
    final theme = AppTheme.lightTheme;
    final canvas = theme.scaffoldBackgroundColor;
    final paper = theme.colorScheme.surface;
    expect(canvas, notebookLightBackground);
    expect(paper, notebookLightPaper);
    expect(paper.computeLuminance(), lessThan(.82));
    expect(canvas.computeLuminance(), lessThan(paper.computeLuminance()));
    expect(paper.r - paper.b, greaterThan(.1));
    expect(canvas.r - canvas.b, greaterThan(.1));
  });

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    test(
      '${theme.brightness.name}: normal text and controls have readable contrast',
      () {
        final colors = theme.colorScheme;
        for (final surface in [
          theme.scaffoldBackgroundColor,
          colors.surface,
          colors.surfaceContainerLow,
          colors.surfaceContainer,
          colors.surfaceContainerHigh,
          colors.surfaceContainerHighest,
        ]) {
          for (final foreground in [
            colors.onSurface,
            colors.onSurfaceVariant,
            colors.primary,
            colors.error,
          ]) {
            expect(
              contrast(foreground, surface),
              greaterThanOrEqualTo(4.5),
              reason: '$foreground on $surface',
            );
          }
          expect(contrast(colors.outline, surface), greaterThanOrEqualTo(3));
        }
        for (final (ink, fill) in [
          (colors.onPrimary, colors.primary),
          (colors.onPrimaryContainer, colors.primaryContainer),
          (colors.onSecondary, colors.secondary),
          (colors.onSecondaryContainer, colors.secondaryContainer),
          (colors.onTertiary, colors.tertiary),
          (colors.onTertiaryContainer, colors.tertiaryContainer),
          (colors.onErrorContainer, colors.errorContainer),
        ]) {
          expect(contrast(ink, fill), greaterThanOrEqualTo(4.5));
        }
        final outlined = theme.outlinedButtonTheme.style!;
        expect(outlined.foregroundColor!.resolve({}), colors.primary);
        expect(outlined.side!.resolve({})!.color, colors.outline);
        final label =
            theme.inputDecorationTheme.floatingLabelStyle
                as WidgetStateTextStyle;
        expect(label.resolve({WidgetState.focused}).color, colors.primary);
        expect(label.resolve({WidgetState.error}).color, colors.error);
      },
    );

    testWidgets(
      '${theme.brightness.name}: confirmation actions follow the dialog theme',
      (tester) async {
        bool? confirmed;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    confirmed = await showConfirmationDialog(
                      context: context,
                      content: 'Keep or clear the draft?',
                      confirmText: 'Clear draft',
                      cancelText: 'Keep editing',
                    );
                  },
                  child: const Text('Open confirmation'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open confirmation'));
        await tester.pumpAndSettle();
        final fill = theme.dialogTheme.backgroundColor!;
        final colors = theme.colorScheme;
        for (final (label, color) in [
          ('Keep editing', colors.primary),
          ('Clear draft', colors.error),
        ]) {
          final action = find.widgetWithText(TextButton, label);
          final button = tester.widget<TextButton>(action);
          final foreground = (button.style ?? theme.textButtonTheme.style!)
              .foregroundColor!
              .resolve({})!;
          expect(foreground, color);
          expect(contrast(foreground, fill), greaterThanOrEqualTo(4.5));
        }
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(confirmed, isFalse);
      },
    );
  }

  testWidgets('system dark does not override the saved notebook choice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    final appearance = await ControllerAppearance.load();
    addTearDown(appearance.dispose);
    const bodyKey = ValueKey('notebook body');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appearance,
        child: Consumer<ControllerAppearance>(
          builder: (_, mode, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode.themeMode,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              appBar: AppBar(
                actions: [
                  UserMenuButton(
                    offlineAccount: 'pin@example.test',
                    offlineLock: () {},
                  ),
                ],
              ),
              body: const SizedBox(key: bodyKey),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Brightness brightness() =>
        Theme.of(tester.element(find.byKey(bodyKey))).brightness;
    expect(brightness(), Brightness.light);
    final loc = lookupAppLocalizations(const Locale('en'));
    for (final expected in [Brightness.dark, Brightness.light]) {
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      final option = find.widgetWithText(
        CheckedPopupMenuItem<String>,
        loc.darkNotebookMode,
      );
      expect(
        tester.widget<CheckedPopupMenuItem<String>>(option).checked,
        brightness() == Brightness.dark,
      );
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(brightness(), expected);
      final restored = await ControllerAppearance.load();
      expect(restored.isDark, expected == Brightness.dark);
      restored.dispose();
    }
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final offline in [false, true]) {
      testWidgets('notebook chrome contrasts in $mode (PIN=$offline)', (
        tester,
      ) async {
        final brightness = mode == ThemeMode.dark
            ? Brightness.dark
            : Brightness.light;
        final chrome = NotebookChrome(brightness);
        final picked = <PageType>[];
        final categories = <AccountCategory>[];
        final loc = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ModelAuthView>(create: (_) => _AuthView()),
              ChangeNotifierProvider(
                create: (_) => ProviderLocale(locale: const Locale('en')),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                appBar: MainPageBar(
                  offlineAccount: offline ? 'pin@example.test' : null,
                  accountAction: const SizedBox.shrink(),
                  pageSelector: PageSelectorControl(
                    pages: const [PageType.home, PageType.personalEvent],
                    selectedPage: PageType.home,
                    onChanged: picked.add,
                  ),
                ),
                body: NotebookActionBar(
                  child: FilledButton(onPressed: () {}, child: Text(loc.save)),
                ),
                bottomNavigationBar: WidgetsLedgerAccountCategoryBar(
                  category: AccountCategory.personal,
                  onChanged: categories.add,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final toolbar = find.byType(AppBar);
        final theme = Theme.of(tester.element(toolbar));
        final themedContext = tester.element(toolbar);
        expect(theme.brightness, brightness);
        expect(
          theme.scaffoldBackgroundColor,
          isNot(theme.colorScheme.surfaceContainerHigh),
        );
        final peach = DashboardNotebookTone.clay.paperTint(themedContext);
        final sage = DashboardNotebookTone.sage.paperTint(themedContext);
        expect(peach, isNot(sage));
        for (final tone in [
          DashboardNotebookTone.clay,
          DashboardNotebookTone.sage,
        ]) {
          expect(
            contrast(tone.accent(themedContext), tone.paperTint(themedContext)),
            greaterThan(4.5),
          );
        }
        expect(theme.appBarTheme.backgroundColor, chrome.surface);
        expect(theme.appBarTheme.foregroundColor, chrome.ink);
        expect(tester.widget<AppBar>(toolbar).backgroundColor, isNull);
        final footerSurface = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(NotebookActionBar),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(footerSurface.color, chrome.surface);
        expect(contrast(chrome.ink, chrome.surface), greaterThan(4.5));
        expect(contrast(chrome.mutedInk, chrome.surface), greaterThan(4.5));
        expect(contrast(chrome.selectedInk, chrome.selected), greaterThan(4.5));
        final tab = tester.widget<TabBar>(find.byType(TabBar));
        expect((tab.indicator! as BoxDecoration).color, chrome.selected);
        expect(tab.controller!.index, 0);
        await tester.tap(find.text(loc.accountProject));
        await tester.pumpAndSettle();
        expect(categories, [AccountCategory.project]);
        await tester.tap(find.byType(DropdownButton<PageType>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(loc.personalEvent).last);
        await tester.pumpAndSettle();
        expect(picked, [PageType.personalEvent]);
      });
    }
  }
}

class _AuthView extends ChangeNotifier implements ModelAuthView {
  @override
  String? get account => 'member@example.test';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
