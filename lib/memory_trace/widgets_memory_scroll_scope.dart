import 'package:flutter/widgets.dart';

/// Keeps the active filter's scroll position across refreshes and map toggles.
/// Changing the filter starts a fresh scope, even when returning to an old city.
class WidgetsMemoryScrollScope extends StatefulWidget {
  const WidgetsMemoryScrollScope({
    super.key,
    required this.filter,
    required this.child,
  });

  final Object filter;
  final Widget child;

  @override
  State<WidgetsMemoryScrollScope> createState() =>
      _WidgetsMemoryScrollScopeState();
}

class _WidgetsMemoryScrollScopeState extends State<WidgetsMemoryScrollScope> {
  PageStorageBucket _bucket = PageStorageBucket();

  @override
  void didUpdateWidget(covariant WidgetsMemoryScrollScope oldWidget) {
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
