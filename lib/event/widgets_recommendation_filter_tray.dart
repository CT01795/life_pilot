import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Quick filters are visible whenever the main search panel is expanded.
class WidgetsRecommendationFilterTray extends StatelessWidget {
  const WidgetsRecommendationFilterTray({
    super.key,
    required this.filters,
    required this.onToggle,
    required this.onAgeSelected,
  });

  final RecommendationQuickFilters filters;
  final ValueChanged<RecommendationQuickFilter> onToggle;
  final ValueChanged<RecommendationAgeBand> onAgeSelected;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final options = [
      (RecommendationQuickFilter.free, loc.free, Icons.local_offer_outlined),
      (RecommendationQuickFilter.indoor, loc.indoor, Icons.home_outlined),
      (RecommendationQuickFilter.outdoor, loc.outdoor, Icons.park_outlined),
    ];
    String ageLabel(RecommendationAgeBand age) =>
        age == RecommendationAgeBand.any
        ? loc.recommendationAnyAge
        : loc.recommendationAgeRange(age.min!, age.max!);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (filter, label, icon) in options)
                FilterChip(
                  avatar: Icon(icon, size: 16),
                  label: Text(label),
                  selected: filters.includes(filter),
                  selectedColor: chrome.selected,
                  onSelected: (_) => onToggle(filter),
                ),
              PopupMenuButton<RecommendationAgeBand>(
                tooltip: loc.recommendationChooseAge,
                initialValue: filters.age,
                color: chrome.surface,
                onSelected: onAgeSelected,
                itemBuilder: (_) => [
                  for (final age in RecommendationAgeBand.values)
                    CheckedPopupMenuItem(
                      value: age,
                      checked: age == filters.age,
                      child: Text(ageLabel(age)),
                    ),
                ],
                child: Chip(
                  avatar: const Icon(Icons.child_care_outlined, size: 16),
                  label: Text(
                    filters.age == RecommendationAgeBand.any
                        ? loc.recommendationChooseAge
                        : ageLabel(filters.age),
                  ),
                  backgroundColor: filters.age == RecommendationAgeBand.any
                      ? chrome.surface
                      : chrome.selected,
                ),
              ),
            ],
          ),
          if (filters.isActive)
            Text(
              loc.recommendationUnmarkedFilterHint,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: chrome.mutedInk),
            ),
        ],
      ),
    );
  }
}
