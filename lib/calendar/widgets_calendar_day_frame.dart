import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';

class CalendarDayDialogFrame extends StatelessWidget {
  const CalendarDayDialogFrame({
    super.key,
    required this.date,
    required this.count,
    required this.eventBuilder,
    required this.onAdd,
    required this.onClose,
  });
  final DateTime date;
  final int count;
  final IndexedWidgetBuilder eventBuilder;
  final VoidCallback onAdd;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: Insets.h6,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Stack(
          children: [
            Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: (count == 0 ? 1 : count) + 1,
                itemBuilder: (context, index) => index == 0
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            DateFormat.Md(loc.localeName).format(date),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          IconButton(
                            tooltip: loc.add,
                            icon: const Icon(Icons.add),
                            onPressed: onAdd,
                          ),
                        ],
                      )
                    : count == 0
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          loc.calendarDayEmpty,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : eventBuilder(context, index - 1),
              ),
            ),
            PositionedDirectional(
              end: 4,
              child: IconButton.filledTonal(
                tooltip: loc.close,
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
