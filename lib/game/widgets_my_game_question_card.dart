import 'package:flutter/material.dart';

/// Shared presentation for local and online question management.
class WidgetsMyGameQuestionCard extends StatelessWidget {
  const WidgetsMyGameQuestionCard({
    required this.title,
    required this.details,
    this.trailing,
    this.onTap,
    super.key,
  });

  final String title;
  final Widget details;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Card(
      margin: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: ListTile(
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: details,
        trailing: trailing,
        onTap: onTap,
      ),
    ),
  );
}
