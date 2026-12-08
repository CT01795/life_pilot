import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';

class MemoryCityFilters extends StatefulWidget {
  const MemoryCityFilters({
    super.key,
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
  State<MemoryCityFilters> createState() => _MemoryCityFiltersState();
}

class _MemoryCityFiltersState extends State<MemoryCityFilters> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant MemoryCityFilters oldWidget) {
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
              selectedColor: const Color(0xFFF0DFF4),
              side: BorderSide(
                color: city == widget.selected
                    ? const Color(0xFF8A5597)
                    : const Color(0xFFE2D9E5),
              ),
              labelStyle: TextStyle(
                color: city == widget.selected
                    ? const Color(0xFF70417B)
                    : const Color(0xFF625768),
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

class MemoryEmptyState extends StatelessWidget {
  const MemoryEmptyState({super.key, required this.text, this.onClear});
  final String text;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 48,
            color: Color(0xFF829097),
          ),
          Gaps.h12,
          Text(text, textAlign: TextAlign.center),
          if (onClear != null) ...[
            Gaps.h16,
            OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.filter_alt_off_rounded),
              label: Text(AppLocalizations.of(context)!.clear),
            ),
          ],
        ],
      ),
    ),
  );
}

class MemoryLoadError extends StatelessWidget {
  const MemoryLoadError({super.key, required this.onRetry});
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

/// Only the results are replaced; the search controls remain interactive.
class MemoryResultsLoad extends StatelessWidget {
  const MemoryResultsLoad({
    super.key,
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
      ? Center(child: MemoryLoadError(onRetry: onRetry))
      : child;
}

/// Status for a refresh while keeping the existing timeline mounted.
class MemoryRefreshFeedback extends StatelessWidget {
  const MemoryRefreshFeedback({
    super.key,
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
      ? MemoryLoadError(onRetry: onRetry)
      : const SizedBox.shrink();
}
