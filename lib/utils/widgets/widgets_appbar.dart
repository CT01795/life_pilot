import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_appbar_actions.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';

class AppBarMenuAction {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AppBarMenuAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });
}

AppBar widgetsWhiteAppBar({
  required String title,
  Widget? titleWidget,
  required ControllerAppBarActions handler,
  required AppLocalizations loc,
  Future<void> Function()? onRefresh,
  String? refreshTooltip,
  bool isRefreshing = false,
  bool enableSearchAndExport = false,
  required bool enableUpload,
  bool showMap = false,
  VoidCallback? onToggleMap,
  List<AppBarMenuAction> extraMenuActions = const [],
}) {
  return AppBar(
    titleSpacing: titleWidget == null ? NavigationToolbar.kMiddleSpacing : 4,
    title:
        titleWidget ??
        Text(
          title,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
    backgroundColor: Colors.white,
    foregroundColor: Colors.black,
    elevation: 0,
    actions: buildEventToolbarActions(
      loc: loc,
      onRefresh: onRefresh,
      refreshTooltip: refreshTooltip,
      isRefreshing: isRefreshing,
      onSearch: enableSearchAndExport ? handler.toggleSearchPanel : null,
      onExport: enableSearchAndExport
          ? () async {
              AppNavigator.showSnackBar(await handler.exportEvents(loc));
            }
          : null,
      onUpload: enableSearchAndExport && enableUpload
          ? () async {
              AppNavigator.showSnackBar(await handler.uploadEvents(loc));
            }
          : null,
      showMap: showMap,
      onToggleMap: onToggleMap,
      extraMenuActions: extraMenuActions,
    ),
  );
}

List<Widget> buildEventToolbarActions({
  required AppLocalizations loc,
  VoidCallback? onAdd,
  bool addEnabled = true,
  Future<void> Function()? onRefresh,
  String? refreshTooltip,
  bool isRefreshing = false,
  VoidCallback? onSearch,
  VoidCallback? onExport,
  VoidCallback? onUpload,
  String? exportLabel,
  bool showMap = false,
  VoidCallback? onToggleMap,
  List<AppBarMenuAction> extraMenuActions = const [],
}) {
  final List<Widget> actions = [];
  final List<AppBarMenuAction> menuActions = [];

  if (onToggleMap != null) {
    menuActions.add(
      AppBarMenuAction(
        icon: showMap ? Icons.view_agenda_outlined : Icons.map_outlined,
        label: showMap ? loc.switchToList : loc.switchToMap,
        onPressed: onToggleMap,
      ),
    );
  }

  if (onRefresh != null) {
    menuActions.add(
      AppBarMenuAction(
        icon: Icons.refresh,
        label: refreshTooltip ?? loc.eventRefresh,
        isLoading: isRefreshing,
        onPressed: isRefreshing ? null : () => onRefresh(),
      ),
    );
  }

  if (onSearch != null) {
    actions.add(
      IconButton(
        icon: const Icon(Icons.search),
        tooltip: loc.search,
        onPressed: onSearch,
      ),
    );
  }
  if (onExport != null) {
    menuActions.add(
      AppBarMenuAction(
        icon: Icons.download,
        label: exportLabel ?? loc.exportExcel,
        onPressed: onExport,
      ),
    );
  }
  if (onUpload != null) {
    menuActions.add(
      AppBarMenuAction(
        icon: Icons.upload,
        label: loc.uploadExcel,
        onPressed: onUpload,
      ),
    );
  }

  if (onAdd != null) {
    actions.add(
      IconButton(
        icon: const Icon(Icons.add),
        tooltip: loc.eventAdd,
        onPressed: addEnabled ? onAdd : null,
      ),
    );
  }

  menuActions.addAll(extraMenuActions);
  if (menuActions.isNotEmpty) {
    actions.add(
      PopupMenuButton<VoidCallback>(
        tooltip: loc.moreActions,
        icon: const Icon(Icons.more_vert),
        onSelected: (callback) => callback(),
        itemBuilder: (_) => menuActions
            .map(
              (action) => PopupMenuItem<VoidCallback>(
                value: action.onPressed,
                enabled: action.onPressed != null,
                child: Row(
                  children: [
                    if (action.isLoading)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(action.icon, size: 20),
                    Gaps.w12,
                    Expanded(child: Text(action.label)),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  return actions;
}
