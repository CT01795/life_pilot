import 'package:flutter/widgets.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';

class WidgetsMemorySearchPanel extends StatelessWidget {
  const WidgetsMemorySearchPanel({super.key, required this.state});

  final MemorySearchPanel state;

  @override
  Widget build(BuildContext context) => !state.visible
      ? const SizedBox.shrink()
      : buildEventSearchPanel(
          loc: AppLocalizations.of(context)!,
          captureDateScope: state.captureDateScope,
          filter: state.filter,
          textController: state.text,
          showDate: true,
          onChanged: state.changeKeywords,
          onSubmitted: state.submitKeywords,
          onRemoveTag: state.removeTag,
          onStart: state.updateStart,
          onEnd: state.updateEnd,
        );
}
