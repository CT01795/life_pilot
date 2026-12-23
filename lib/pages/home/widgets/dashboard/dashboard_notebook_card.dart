import 'package:flutter/material.dart';

import 'package:life_pilot/utils/widgets/notebook_palette.dart';

export 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// A home-only paper surface; text still follows the app's theme and scale.
class DashboardNotebookCard extends StatelessWidget {
  const DashboardNotebookCard({
    super.key,
    required this.tone,
    required this.child,
    this.prominent = false,
  });

  final DashboardNotebookTone tone;
  final Widget child;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = tone.accent(context);
    final dark = scheme.brightness == Brightness.dark;
    final paper = notebookPaper(context);
    final radius = BorderRadius.circular(prominent ? 24 : 20);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: paper,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: accent.withValues(alpha: dark ? .30 : .18)),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                accent.withValues(alpha: prominent ? .12 : .05),
                paper,
              ),
              paper,
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}
