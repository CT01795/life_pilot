import 'package:life_pilot/l10n/app_localizations.dart';

/// Formats display text only. Keep catalog keys unchanged in game selections,
/// question-bank requests and progress records.
String publicGameLabel(AppLocalizations loc, String catalogName) =>
    switch (catalogName.trim().toLowerCase()) {
      'mario translation' => loc.translationAdventureTitle,
      'scratch' => loc.scratchGameTitle,
      'scratch (maze)' => loc.scratchMazeTitle,
      _ => catalogName,
    };
