import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class AppTheme {
  static final ThemeData lightTheme = _build(Brightness.light);
  static final ThemeData darkTheme = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final chrome = NotebookChrome(brightness);
    final scheme = dark
        ? const ColorScheme.dark(
            primary: Color(0xFFB4D9BA),
            onPrimary: Color(0xFF203728),
            primaryContainer: Color(0xFF405948),
            onPrimaryContainer: Color(0xFFE9F4DE),
            secondary: Color(0xFFD9C4AB),
            onSecondary: Color(0xFF34271C),
            secondaryContainer: Color(0xFF554638),
            onSecondaryContainer: Color(0xFFF5E7D6),
            tertiary: Color(0xFFF1B7A0),
            onTertiary: Color(0xFF492C21),
            tertiaryContainer: Color(0xFF604A40),
            onTertiaryContainer: Color(0xFFFFE8DD),
            error: Color(0xFFFFB4A9),
            onError: Color(0xFF561E1A),
            errorContainer: Color(0xFF68342C),
            onErrorContainer: Color(0xFFFFDAD1),
            surface: Color(0xFF36312D),
            surfaceDim: Color(0xFF302C28),
            surfaceBright: Color(0xFF585049),
            surfaceContainerLowest: Color(0xFF302C28),
            surfaceContainerLow: Color(0xFF3C3631),
            surfaceContainer: Color(0xFF423B35),
            surfaceContainerHigh: Color(0xFF4A423B),
            surfaceContainerHighest: Color(0xFF524941),
            onSurface: Color(0xFFF4EDE3),
            onSurfaceVariant: Color(0xFFD2C7BA),
            outline: Color(0xFFA99A8C),
            outlineVariant: Color(0xFF6F6359),
          )
        : ThemeData.light().colorScheme.copyWith(
            primary: const Color(0xFF30513A),
            onPrimary: const Color(0xFFFBF2E1),
            primaryContainer: const Color(0xFFE2EDDC),
            onPrimaryContainer: const Color(0xFF2D5037),
            secondary: const Color(0xFF645040),
            onSecondary: const Color(0xFFFBF2E1),
            secondaryContainer: const Color(0xFFEBDAC5),
            onSecondaryContainer: const Color(0xFF4E3C2E),
            tertiary: const Color(0xFF79422F),
            onTertiary: const Color(0xFFFBF2E1),
            tertiaryContainer: const Color(0xFFF8DECC),
            onTertiaryContainer: const Color(0xFF673723),
            error: const Color(0xFF912C22),
            onError: const Color(0xFFFFF1E9),
            errorContainer: const Color(0xFFF8DDD5),
            onErrorContainer: const Color(0xFF6D231C),
            surface: notebookLightPaper,
            surfaceDim: const Color(0xFFE1CBB2),
            surfaceBright: const Color(0xFFF8EAD7),
            surfaceContainerLowest: const Color(0xFFF8EAD7),
            surfaceContainerLow: const Color(0xFFF4E5D0),
            surfaceContainer: const Color(0xFFF1E1CB),
            surfaceContainerHigh: const Color(0xFFECDBC4),
            surfaceContainerHighest: const Color(0xFFE6D3B9),
            onSurface: chrome.ink,
            onSurfaceVariant: chrome.mutedInk,
            outline: const Color(0xFF796654),
            outlineVariant: chrome.line,
          );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      primaryColor: scheme.primary,
      scaffoldBackgroundColor: dark ? scheme.surface : notebookLightBackground,
      chipTheme: ChipThemeData(
        selectedColor: chrome.selected,
        secondarySelectedColor: chrome.selected,
        secondaryLabelStyle: TextStyle(color: chrome.selectedInk),
      ),
      textTheme: const TextTheme().apply(
        fontSizeFactor: 1.5,
        bodyColor: chrome.ink,
        displayColor: chrome.ink,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: scheme.onPrimary,
          backgroundColor: scheme.primary,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: scheme.primary)
            .copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? scheme.onSurface.withValues(alpha: .24)
                      : scheme.outline,
                ),
              ),
            ),
      ),
      iconTheme: const IconThemeData(size: 36),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          iconSize: WidgetStatePropertyAll(28),
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: chrome.surface,
        foregroundColor: chrome.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: chrome.ink, size: 28),
        actionsIconTheme: IconThemeData(color: chrome.ink, size: 28),
        shape: Border(bottom: BorderSide(color: chrome.line)),
      ),
      bottomAppBarTheme: BottomAppBarThemeData(
        color: chrome.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.error)
                ? scheme.error
                : states.contains(WidgetState.disabled)
                ? scheme.onSurface.withValues(alpha: .38)
                : scheme.primary,
          ),
        ),
        labelStyle: TextStyle(color: chrome.mutedInk),
        hintStyle: TextStyle(color: chrome.mutedInk),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );
  }
}
