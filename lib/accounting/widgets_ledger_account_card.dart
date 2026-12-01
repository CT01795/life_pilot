import 'package:flutter/material.dart';
import 'package:life_pilot/utils/const.dart';

/// One account-card layout. Callers supply the data and permitted actions.
class WidgetsLedgerAccountCard extends StatelessWidget {
  const WidgetsLedgerAccountCard({
    required this.title,
    required this.image,
    required this.totals,
    required this.onOpen,
    this.belowTotals,
    this.actions = const [],
    super.key,
  });

  final String title;
  final Widget image;
  final Widget totals;
  final Widget? belowTotals;
  final VoidCallback onOpen;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.grey[50],
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    elevation: 2,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            image,
            SizedBox(width: MediaQuery.sizeOf(context).width < 400 ? 8 : 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212121),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Gaps.h4,
                  totals,
                  ?belowTotals,
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Column(mainAxisSize: MainAxisSize.min, children: actions),
          ],
        ),
      ),
    ),
  );
}
