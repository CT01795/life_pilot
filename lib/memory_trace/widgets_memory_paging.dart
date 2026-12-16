import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/model_memory_paging.dart';

class WidgetsMemoryPaging extends StatelessWidget {
  const WidgetsMemoryPaging({
    super.key,
    required this.state,
    required this.onLoadMore,
  });

  final MemoryPaging state;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Center(
        child: state.loading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : !state.failed && !state.hasMore
            ? Text(loc.noMoreData, textAlign: TextAlign.center)
            : TextButton(
                onPressed: state.enabled ? onLoadMore : null,
                child: Text(state.failed ? loc.retry : loc.clickHereToSeeMore),
              ),
      ),
    );
  }
}
