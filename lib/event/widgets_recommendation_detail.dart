import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Shared, read-only layout for the two recommendation kinds. The caller
/// supplies the reviewed cover and the actions already allowed for the item.
class WidgetsRecommendationDetail extends StatelessWidget {
  const WidgetsRecommendationDetail({
    super.key,
    required this.event,
    required this.attraction,
    required this.heading,
    required this.onOpenMap,
    required this.onOpenSource,
    required this.onOpenSubEventSource,
    this.cover,
    this.tags,
    this.reviewStatus,
    this.highlights,
  });

  final EventViewModel event;
  final bool attraction;
  final Widget heading;
  final Widget? cover, tags, reviewStatus, highlights;
  final VoidCallback? onOpenMap, onOpenSource;
  final ValueChanged<EventViewModel> onOpenSubEventSource;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tone = attraction
        ? DashboardNotebookTone.sage
        : DashboardNotebookTone.clay;
    final ink = tone.accent(context);
    final city = event.event.city.trim();
    final place = event.event.location.trim();
    final category = event.event.type.trim();
    final summary = <Widget>[
      if (!attraction && event.dateRange.trim().isNotEmpty)
        _DetailLine(Icons.event_available_outlined, event.dateRange, ink),
      if (city.isNotEmpty) _DetailLine(Icons.location_city_outlined, city, ink),
      if (place.isNotEmpty) _DetailLine(Icons.place_outlined, place, ink),
      if (attraction && category.isNotEmpty)
        _DetailLine(Icons.sell_outlined, category, ink),
      if (attraction && event.businessHours.isNotEmpty)
        _DetailLine(
          Icons.schedule_outlined,
          '${loc.businessHours} · ${event.businessHours}',
          ink,
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: heading),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                color: tone.paperTint(context),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: summary,
                ),
              ),
            ),
          ],
          if (onOpenSource != null || onOpenMap != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (onOpenSource != null)
                  FilledButton.icon(
                    onPressed: onOpenSource,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(loc.recommendationOpenSource),
                  ),
                if (onOpenMap != null)
                  OutlinedButton.icon(
                    onPressed: onOpenMap,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: Text(loc.openMap),
                  ),
              ],
            ),
          ],
          ?reviewStatus,
          if (cover != null) ...[
            const SizedBox(height: 14),
            ClipRRect(borderRadius: BorderRadius.circular(14), child: cover),
          ],
          if (event.description.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            SelectionArea(
              child: Text(
                event.description,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ),
          ],
          if (tags != null) ...[const SizedBox(height: 12), tags!],
          ?highlights,
          if (event.subEvents.isNotEmpty) ...[
            const SizedBox(height: 22),
            Semantics(
              header: true,
              child: Text(
                loc.calendarSubEvents,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 10),
            for (final sub in event.subEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(color: ink, width: 3),
                    ),
                  ),
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (sub.dateRange.trim().isNotEmpty)
                        _DetailLine(
                          Icons.schedule_outlined,
                          sub.dateRange,
                          ink,
                        ),
                      Text(sub.name, style: theme.textTheme.titleSmall),
                      if (sub.hasLocation)
                        _DetailLine(
                          Icons.place_outlined,
                          sub.locationDisplay,
                          ink,
                        ),
                      if (sub.tags.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final tag in sub.tags) Chip(label: Text(tag)),
                          ],
                        ),
                      if (sub.masterUrl?.trim().isNotEmpty == true)
                        TextButton.icon(
                          onPressed: () => onOpenSubEventSource(sub),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: Text(loc.recommendationOpenSource),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.icon, this.text, this.ink);

  final IconData icon;
  final String text;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Icon(icon, color: ink, size: 19)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: ink, height: 1.3)),
        ),
      ],
    ),
  );
}
