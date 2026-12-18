import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/controller_ledger_overview_opening.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<void> openLedgerOverviewDetail({
  required BuildContext context,
  required ControllerLedgerOverviewOpening opening,
  required RouteViewScope scope,
  required Widget Function(BuildContext, VoidCallback) buildDetail,
  required Future<void> Function() refreshAccount,
}) {
  final route = ModalRoute.of(context);
  bool current() => context.mounted && scope.isCurrent();
  return opening.run(
    isCurrent: () => current() && (route?.isCurrent ?? true),
    open: () async {
      var changed = false;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WidgetsRouteScope(
            changes: scope.changes,
            isCurrent: scope.isCurrent,
            child: Builder(
              builder: (detail) => buildDetail(detail, () => changed = true),
            ),
          ),
        ),
      );
      if (changed && current()) await refreshAccount();
    },
  );
}
