import 'package:flutter/material.dart';

/// Gives a bounded search surface its own visible, draggable scrollbar.
class WidgetsSearchScroll extends StatefulWidget {
  const WidgetsSearchScroll({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  State<WidgetsSearchScroll> createState() => _WidgetsSearchScrollState();
}

class _WidgetsSearchScrollState extends State<WidgetsSearchScroll> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      interactive: true,
      child: SingleChildScrollView(
        controller: _controller,
        padding: widget.padding,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: widget.child,
      ),
    ),
  );
}
