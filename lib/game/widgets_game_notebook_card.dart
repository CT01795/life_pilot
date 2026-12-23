import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class GameNotebookCard extends StatelessWidget {
  const GameNotebookCard({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    this.tone = DashboardNotebookTone.sage,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final DashboardNotebookTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = tone.accent(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: notebookPaper(context),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: accent.withValues(alpha: .25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Icon(icon, color: accent),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
