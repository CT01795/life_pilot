import 'package:flutter/material.dart';

const notebookLightBackground = Color(0xFFEAD8C0);
const notebookLightPaper = Color(0xFFF4E5D0);

enum DashboardNotebookTone { sage, clay, honey, lilac }

extension DashboardNotebookColors on DashboardNotebookTone {
  Color paperTint(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (this) {
      DashboardNotebookTone.sage =>
        dark ? const Color(0xFF465849) : const Color(0xFFE0E8D2),
      DashboardNotebookTone.clay =>
        dark ? const Color(0xFF604A40) : const Color(0xFFF8DECC),
      DashboardNotebookTone.honey =>
        dark ? const Color(0xFF5B503C) : const Color(0xFFF3E2BE),
      DashboardNotebookTone.lilac =>
        dark ? const Color(0xFF51495C) : const Color(0xFFECE2EF),
    };
  }

  Color accent(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (scheme.brightness == Brightness.dark) {
      return switch (this) {
        DashboardNotebookTone.sage => const Color(0xFFA8D4B1),
        DashboardNotebookTone.clay => const Color(0xFFF1B7A0),
        DashboardNotebookTone.honey => const Color(0xFFE9C980),
        DashboardNotebookTone.lilac => const Color(0xFFCFC0EF),
      };
    }
    return switch (this) {
      DashboardNotebookTone.sage => const Color(0xFF38654B),
      DashboardNotebookTone.clay => const Color(0xFF8A4C37),
      DashboardNotebookTone.honey => const Color(0xFF785719),
      DashboardNotebookTone.lilac => const Color(0xFF655489),
    };
  }
}

Color notebookPaper(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return scheme.brightness == Brightness.dark
      ? scheme.surfaceContainerHigh
      : notebookLightPaper;
}

/// Shared visual tokens for navigation and fixed action areas.
class NotebookChrome {
  const NotebookChrome(Brightness brightness)
    : surface = brightness == Brightness.dark
          ? const Color(0xFF46403A)
          : notebookLightPaper,
      ink = brightness == Brightness.dark
          ? const Color(0xFFF4EDE3)
          : const Color(0xFF332E28),
      mutedInk = brightness == Brightness.dark
          ? const Color(0xFFD2C7BA)
          : const Color(0xFF625246),
      line = brightness == Brightness.dark
          ? const Color(0xFF6F6359)
          : const Color(0xFFCCB69E),
      selected = brightness == Brightness.dark
          ? const Color(0xFF3D5946)
          : const Color(0xFFE2EDDC),
      selectedInk = brightness == Brightness.dark
          ? const Color(0xFFE0F1DD)
          : const Color(0xFF2D5037);

  factory NotebookChrome.of(BuildContext context) =>
      NotebookChrome(Theme.of(context).brightness);

  final Color surface, ink, mutedInk, line, selected, selectedInk;
}
