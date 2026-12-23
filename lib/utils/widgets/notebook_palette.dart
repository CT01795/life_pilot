import 'package:flutter/material.dart';

enum DashboardNotebookTone { sage, clay, honey, lilac }

extension DashboardNotebookColors on DashboardNotebookTone {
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
      : const Color(0xFFFFFCF6);
}
