import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_regions.dart';

class WidgetsEventMap extends StatelessWidget {
  final Map<String, int> counts;
  final ValueChanged<String> onCitySelected;

  const WidgetsEventMap({
    super.key,
    required this.counts,
    required this.onCitySelected,
  });

  @override
  Widget build(BuildContext context) {
    final groups = partitionEventRegionCounts(counts);
    final mapCounts = groups.mainland;
    final otherCounts = groups.other;
    final colors = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colors.surfaceContainerLow,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 520,
                  maxHeight: 680,
                ),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: WidgetsTaiwanRegionMap(
                    counts: mapCounts,
                    markerBuilder: (entry) => _countButton(entry, colors),
                  ),
                ),
              ),
            ),
          ),
          if (otherCounts.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              color: colors.surfaceContainerHigh,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: otherCounts.entries
                    .map(
                      (entry) => ActionChip(
                        avatar: const Icon(Icons.public_rounded, size: 17),
                        label: Text('${entry.key}  ${entry.value}'),
                        onPressed: () => onCitySelected(entry.key),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _countButton(MapEntry<String, int> entry, ColorScheme colors) {
    return Tooltip(
      message: '${entry.key} ${entry.value}',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onCitySelected(entry.key),
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Material(
                color: colors.primary,
                elevation: 5,
                shape: const CircleBorder(),
                child: SizedBox.square(
                  dimension: 34,
                  child: Center(
                    child: Text(
                      '${entry.value}',
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bundled map and region placement; callers choose how pins look and act.
class WidgetsTaiwanRegionMap extends StatelessWidget {
  const WidgetsTaiwanRegionMap({
    super.key,
    required this.counts,
    required this.markerBuilder,
    this.markerSize = 44,
  });

  final Map<String, int> counts;
  final Widget Function(MapEntry<String, int>) markerBuilder;
  final double markerSize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Image.asset('assets/maps/taiwan.png', fit: BoxFit.contain),
        for (final entry in counts.entries)
          if (eventRegionPositions[entry.key] case final position?)
            Positioned(
              left: constraints.maxWidth * position.dx - markerSize / 2,
              top: constraints.maxHeight * position.dy - markerSize / 2,
              width: markerSize,
              height: markerSize,
              child: markerBuilder(entry),
            ),
      ],
    ),
  );
}
