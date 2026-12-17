import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<int?> showGameLevelPicker(
  BuildContext context, {
  required List<int> levels,
  required int? selected,
  required int unlockedMaxLevel,
  required RouteViewScope scope,
}) async {
  if (!context.mounted || !scope.isCurrent()) return null;
  final level = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (_) => WidgetsRouteScope(
      changes: scope.changes,
      isCurrent: scope.isCurrent,
      child: _GameLevelPicker(
        levels: levels,
        selected: selected,
        unlockedMaxLevel: unlockedMaxLevel,
      ),
    ),
  );
  return context.mounted && scope.isCurrent() ? level : null;
}

class _GameLevelPicker extends StatefulWidget {
  const _GameLevelPicker({
    required this.levels,
    required this.selected,
    required this.unlockedMaxLevel,
  });

  final List<int> levels;
  final int? selected;
  final int unlockedMaxLevel;

  @override
  State<_GameLevelPicker> createState() => _GameLevelPickerState();
}

class _GameLevelPickerState extends State<_GameLevelPicker> {
  static const _rowHeight = 56.0;
  late final _scroll = ScrollController(
    initialScrollOffset:
        widget.levels
            .indexOf(widget.selected ?? -1)
            .clamp(0, widget.levels.length) *
        _rowHeight,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return FractionallySizedBox(
      heightFactor: 0.75,
      child: Column(
        children: [
          Text(loc.gameLevel, style: Theme.of(context).textTheme.titleLarge),
          Gaps.h8,
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              itemExtent: _rowHeight,
              itemCount: widget.levels.length,
              itemBuilder: (context, index) {
                final level = widget.levels[index];
                final locked = level > widget.unlockedMaxLevel;
                return ListTile(
                  enabled: !locked,
                  title: Text('${loc.gameLevel} $level'),
                  trailing: locked
                      ? const Icon(Icons.lock_outline)
                      : level == widget.selected
                      ? const Icon(Icons.check)
                      : null,
                  onTap: locked ? null : () => Navigator.pop(context, level),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
