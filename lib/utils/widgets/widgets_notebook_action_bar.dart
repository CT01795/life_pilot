import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Fixed form actions sit on paper; only the primary button carries solid ink.
class NotebookActionBar extends StatelessWidget {
  const NotebookActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final chrome = NotebookChrome.of(context);
    return Material(
      color: chrome.surface,
      shape: Border(top: BorderSide(color: chrome.line)),
      child: child,
    );
  }
}
