import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_map.dart' show WidgetsEventMap;
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_filters.dart';
import 'package:life_pilot/memory_trace/widgets_memory_scroll_scope.dart';

/// Presents the memory browser without depending on a data source.
class WidgetsMemoryResults extends StatelessWidget {
  const WidgetsMemoryResults({
    super.key,
    required this.counts,
    required this.total,
    required this.selectedCity,
    required this.onSelectedCity,
    required this.scrollScope,
    required this.hasSnapshot,
    required this.loading,
    required this.failed,
    required this.onRetry,
    required this.empty,
    required this.showMap,
    required this.list,
    this.onClear,
  });

  final Map<String, int> counts;
  final int total;
  final String? selectedCity;
  final ValueChanged<String?> onSelectedCity;
  final Object scrollScope;
  final bool hasSnapshot, loading, failed, empty, showMap;
  final VoidCallback onRetry;
  final VoidCallback? onClear;
  final Widget list;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      MemoryCityFilters(
        counts: counts,
        total: total,
        selected: selectedCity,
        onSelected: onSelectedCity,
      ),
      if (hasSnapshot)
        MemoryRefreshFeedback(
          loading: loading,
          failed: failed,
          onRetry: onRetry,
        ),
      Expanded(
        child: WidgetsMemoryScrollScope(
          filter: scrollScope,
          child: MemoryResultsLoad(
            loading: !hasSnapshot && loading,
            failed: !hasSnapshot && failed,
            onRetry: onRetry,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeOut,
              child: empty
                  ? KeyedSubtree(
                      key: const ValueKey('empty'),
                      child: MemoryEmptyState(
                        text: AppLocalizations.of(context)!.memoryTraceZero,
                        onClear: onClear,
                      ),
                    )
                  : showMap
                  ? KeyedSubtree(
                      key: const ValueKey('map'),
                      child: WidgetsEventMap(
                        counts: counts,
                        onCitySelected: onSelectedCity,
                      ),
                    )
                  : KeyedSubtree(key: const ValueKey('list'), child: list),
            ),
          ),
        ),
      ),
    ],
  );
}
