import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

/// Empty results can be refined without discarding the current selection.
class WidgetsEmptyFilterActions extends StatelessWidget {
  const WidgetsEmptyFilterActions({super.key, this.onAdjust, this.onClear});

  final VoidCallback? onAdjust, onClear;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        if (onAdjust != null)
          FilledButton.tonalIcon(
            onPressed: onAdjust,
            icon: const Icon(Icons.tune_rounded),
            label: Text(loc.adjustSearchFilters),
          ),
        if (onClear != null)
          TextButton.icon(
            onPressed: onClear,
            icon: const Icon(Icons.filter_alt_off_rounded),
            label: Text(loc.clear),
          ),
      ],
    );
  }
}
