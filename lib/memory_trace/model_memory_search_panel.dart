import 'package:flutter/widgets.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Controller-provided state and actions for the two memory search views.
final class MemorySearchPanel {
  const MemorySearchPanel({
    required this.visible,
    required this.filter,
    required this.text,
    required this.captureDateScope,
    required this.captureBrowseScope,
    required this.changeKeywords,
    required this.submitKeywords,
    required this.removeTag,
    required this.updateStart,
    required this.updateEnd,
    required this.updateRange,
  });

  final bool visible;
  final SearchFilter filter;
  final TextEditingController text;
  final RouteViewScope Function() captureDateScope, captureBrowseScope;
  final ValueChanged<String> changeKeywords, removeTag;
  final ValueChanged<String?> submitKeywords;
  final ValueChanged<DateTime?> updateStart, updateEnd;
  final void Function(DateTime?, DateTime?) updateRange;

  static RouteViewScope dateScope({
    required RouteViewScope parent,
    required Listenable controller,
    required bool Function() isCurrent,
    required bool Function() isVisible,
  }) => (
    changes: Listenable.merge([parent.changes, controller]),
    isCurrent: () => parent.isCurrent() && isCurrent() && isVisible(),
  );
}
