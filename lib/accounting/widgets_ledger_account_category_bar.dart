import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class WidgetsLedgerAccountCategoryBar extends StatelessWidget {
  const WidgetsLedgerAccountCategoryBar({
    this.controller,
    this.points = false,
    this.onTap,
    super.key,
  });
  final TabController? controller;
  final bool points;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ColoredBox(
      color: Colors.blueAccent,
      child: SafeArea(
        child: TabBar(
          controller: controller,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          onTap: onTap,
          tabs: [
            Tab(text: loc.accountPersonal),
            Tab(text: points ? loc.pointGroup : loc.accountProject),
          ],
        ),
      ),
    );
  }
}
