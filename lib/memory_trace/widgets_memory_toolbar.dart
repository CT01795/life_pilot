import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/widgets/widgets_appbar.dart';

class WidgetsMemoryToolbar extends StatelessWidget
    implements PreferredSizeWidget {
  const WidgetsMemoryToolbar({
    super.key,
    required this.onAdd,
    required this.canAdd,
    required this.onSearch,
    required this.onRefresh,
    required this.isRefreshing,
    required this.showMap,
    required this.onToggleMap,
    required this.onExport,
    required this.exportState,
    this.onUpload,
    this.nested = false,
  });

  final VoidCallback onAdd;
  final bool canAdd;
  final VoidCallback onSearch;
  final Future<void> Function() onRefresh;
  final bool isRefreshing;
  final bool showMap;
  final VoidCallback onToggleMap;
  final VoidCallback onExport;
  final ControllerFileExport exportState;
  final VoidCallback? onUpload;
  final bool nested;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: exportState,
      builder: (context, _) => AppBar(
        primary: !nested,
        automaticallyImplyLeading: !nested,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: Text(
          loc.memoryTrace,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: buildEventToolbarActions(
          loc: loc,
          onAdd: onAdd,
          addEnabled: canAdd,
          onSearch: onSearch,
          onRefresh: onRefresh,
          isRefreshing: isRefreshing,
          showMap: showMap,
          onToggleMap: onToggleMap,
          onExport: onExport,
          isExporting: exportState.running,
          onUpload: onUpload,
        ),
      ),
    );
  }
}
