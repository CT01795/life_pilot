import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_empty_filter_actions.dart';

/// An empty filtered list has no pagination controls or end-of-list notice.
class WidgetsEventEmptyState extends StatelessWidget {
  const WidgetsEventEmptyState({
    super.key,
    required this.message,
    this.onAdjust,
    this.onClear,
  });
  final String message;
  final VoidCallback? onAdjust, onClear;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: NotebookChrome.of(context).mutedInk,
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (onAdjust != null || onClear != null) ...[
            const SizedBox(height: 16),
            WidgetsEmptyFilterActions(onAdjust: onAdjust, onClear: onClear),
          ],
        ],
      ),
    ),
  );
}
