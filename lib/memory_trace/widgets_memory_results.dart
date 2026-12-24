import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_map.dart' show WidgetsEventMap;
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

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
    this.onAdd,
  });

  final Map<String, int> counts;
  final int total;
  final String? selectedCity;
  final ValueChanged<String?> onSelectedCity;
  final Object scrollScope;
  final bool hasSnapshot, loading, failed, empty, showMap;
  final VoidCallback onRetry;
  final VoidCallback? onClear, onAdd;
  final Widget list;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _MemoryCityFilters(
        counts: counts,
        total: total,
        selected: selectedCity,
        onSelected: onSelectedCity,
      ),
      if (hasSnapshot)
        _MemoryRefreshFeedback(
          loading: loading,
          failed: failed,
          onRetry: onRetry,
        ),
      Expanded(
        child: _MemoryScrollScope(
          filter: scrollScope,
          child: _MemoryResultsLoad(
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
                      child: _MemoryEmptyState(
                        isFiltered: onClear != null,
                        onClear: onClear,
                        onAdd: onAdd,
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

/// Keeps the active filter's scroll position across refreshes and map toggles.
/// Changing the filter starts a fresh scope, even when returning to an old city.
class _MemoryScrollScope extends StatefulWidget {
  const _MemoryScrollScope({required this.filter, required this.child});

  final Object filter;
  final Widget child;

  @override
  State<_MemoryScrollScope> createState() => _MemoryScrollScopeState();
}

class _MemoryScrollScopeState extends State<_MemoryScrollScope> {
  PageStorageBucket _bucket = PageStorageBucket();

  @override
  void didUpdateWidget(covariant _MemoryScrollScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) _bucket = PageStorageBucket();
  }

  @override
  Widget build(BuildContext context) => PageStorage(
    key: ObjectKey(_bucket),
    bucket: _bucket,
    child: widget.child,
  );
}

/// Only the results are replaced; the search controls remain interactive.
class _MemoryResultsLoad extends StatelessWidget {
  const _MemoryResultsLoad({
    required this.loading,
    required this.failed,
    required this.onRetry,
    required this.child,
  });

  final bool loading, failed;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) => loading
      ? const Center(child: CircularProgressIndicator())
      : failed
      ? Center(child: _MemoryLoadError(onRetry: onRetry))
      : child;
}

/// Status for a refresh while keeping the existing timeline mounted.
class _MemoryRefreshFeedback extends StatelessWidget {
  const _MemoryRefreshFeedback({
    required this.loading,
    required this.failed,
    required this.onRetry,
  });

  final bool loading, failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => loading
      ? const LinearProgressIndicator()
      : failed
      ? _MemoryLoadError(onRetry: onRetry)
      : const SizedBox.shrink();
}

class _MemoryCityFilters extends StatefulWidget {
  const _MemoryCityFilters({
    required this.counts,
    required this.total,
    required this.selected,
    required this.onSelected,
  });

  final Map<String, int> counts;
  final int total;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  State<_MemoryCityFilters> createState() => _MemoryCityFiltersState();
}

class _MemoryCityFiltersState extends State<_MemoryCityFilters> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant _MemoryCityFilters oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    if (widget.counts.isEmpty && selected == null) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context)!;
    final ink = DashboardNotebookTone.lilac.accent(context);
    final number = NumberFormat.decimalPattern(loc.localeName);
    final cities = {...widget.counts.keys, ?selected}.toList()
      ..sort((a, b) {
        if (a == b) return 0;
        if (a == widget.selected) return -1;
        if (b == widget.selected) return 1;
        final byCount = widget.counts[b]!.compareTo(widget.counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    final list = ListView(
      controller: _scroll,
      padding: kIsWeb
          ? const EdgeInsets.fromLTRB(12, 6, 12, 12)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      scrollDirection: Axis.horizontal,
      children: [
        for (final city in <String?>[null, ...cities])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: city == widget.selected,
              onSelected: (_) => widget.onSelected(city),
              avatar: city == widget.selected
                  ? const Icon(Icons.place_rounded, size: 16)
                  : null,
              label: Text(
                '${city ?? loc.allCities} (${number.format(city == null ? widget.total : widget.counts[city] ?? 0)})',
              ),
              showCheckmark: false,
              selectedColor: ink.withValues(alpha: .16),
              side: BorderSide(
                color: ink.withValues(alpha: city == selected ? .50 : .22),
              ),
              labelStyle: TextStyle(
                color: city == selected
                    ? ink
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: city == widget.selected
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
      ],
    );
    return SizedBox(
      height: kIsWeb ? 58 : 54,
      child: kIsWeb
          ? Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              scrollbarOrientation: ScrollbarOrientation.bottom,
              child: list,
            )
          : list,
    );
  }
}

class _MemoryEmptyState extends StatelessWidget {
  const _MemoryEmptyState({required this.isFiltered, this.onClear, this.onAdd});
  final bool isFiltered;
  final VoidCallback? onClear, onAdd;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          color: notebookPaper(context),
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: DashboardNotebookTone.lilac
                  .accent(context)
                  .withValues(alpha: .24),
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isFiltered
                      ? Icons.search_off_rounded
                      : Icons.photo_album_outlined,
                  size: 48,
                  color: DashboardNotebookTone.lilac.accent(context),
                ),
                Gaps.h12,
                Text(
                  isFiltered ? loc.memoryNoFilterResults : loc.memoryTraceZero,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (isFiltered && onClear != null) ...[
                  Gaps.h16,
                  OutlinedButton.icon(
                    onPressed: onClear,
                    icon: const Icon(Icons.filter_alt_off_rounded),
                    label: Text(loc.clear),
                  ),
                ] else if (!isFiltered && onAdd != null) ...[
                  Gaps.h16,
                  FilledButton.tonalIcon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(loc.eventAdd),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MemoryLoadError extends StatelessWidget {
  const _MemoryLoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.cloud_off_outlined),
        title: Text(loc.dashboardLoadFailed),
        trailing: IconButton(
          tooltip: loc.retry,
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
        ),
      ),
    );
  }
}
