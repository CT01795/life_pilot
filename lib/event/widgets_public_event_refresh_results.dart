import 'package:flutter/material.dart';
import 'package:life_pilot/event/public_event_refresh.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<void> showPublicEventRefreshResults(
  BuildContext context,
  RouteViewScope scope,
  PublicEventRefreshSummary summary,
) async {
  if (!summary.hasAttempts || !context.mounted || !scope.isCurrent()) return;
  final loc = AppLocalizations.of(context)!;
  await showProtectedDialog<void>(
    context: context,
    scope: scope,
    builder: (dialog) => AlertDialog(
      title: Text(loc.eventRefreshSourceResults),
      content: SizedBox(
        width: 520,
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: summary.sources.length + 1,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (_, index) => index == 0
              ? Text(loc.eventRefreshSourceResultsHint)
              : _SourceResult(source: summary.sources[index - 1]),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(loc.close),
        ),
      ],
    ),
  );
}

class _SourceResult extends StatelessWidget {
  const _SourceResult({required this.source});

  final PublicEventSourceResult source;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final number = MaterialLocalizations.of(context).formatDecimal;
    String count(int? value) => value == null ? '—' : number(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(source.url, style: Theme.of(context).textTheme.titleSmall),
        Text(
          source.failed
              ? (source.fetched == null
                    ? loc.eventRefreshSourceReadFailed
                    : loc.eventRefreshSourceWriteUnconfirmed)
              : source.fetched == 0
              ? loc.eventRefreshSourceEmpty
              : loc.eventRefreshSourceSucceeded,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(loc.eventRefreshSourceFetched(count(source.fetched))),
            Text(loc.eventRefreshSourceInserted(count(source.inserted))),
            Text(loc.eventRefreshSourceDuplicates(count(source.duplicates))),
            Text(loc.eventRefreshSourceRejected(count(source.rejected))),
            if (source.failed)
              Text(
                loc.eventRefreshSourceFailedCount(
                  count(source.unconfirmedRows),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
