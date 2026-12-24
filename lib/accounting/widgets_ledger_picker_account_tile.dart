import 'package:flutter/material.dart';

/// A presentation-only row, shared by home and event-linked account pickers.
class WidgetsLedgerPickerAccountTile extends StatelessWidget {
  const WidgetsLedgerPickerAccountTile({
    super.key,
    required this.name,
    required this.tags,
    required this.accent,
    required this.onTap,
    this.currentLabel,
  });

  final String name;
  final List<String> tags;
  final Color accent;
  final VoidCallback? onTap;
  final String? currentLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = currentLabel != null;
    return Semantics(
      selected: current ? true : null,
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        elevation: 0,
        color: theme.colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: accent.withValues(alpha: current ? .72 : .25),
          ),
        ),
        child: ListTile(
          enabled: onTap != null,
          title: Text(name, style: theme.textTheme.titleMedium),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final label in [...tags, ?currentLabel])
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent.withValues(
                        alpha: label == currentLabel ? .17 : .09,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: label == currentLabel
                              ? FontWeight.bold
                              : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          trailing: Icon(
            current ? Icons.check_circle_outline : Icons.chevron_right,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
