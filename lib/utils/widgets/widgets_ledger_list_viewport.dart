import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

/// Shared scroll shell for account overviews and detail lists. Only the View
/// supplies rows and actions; neither mode gets the other's data provider.
class WidgetsLedgerListViewport extends StatelessWidget {
  const WidgetsLedgerListViewport({super.key, required this.slivers});

  WidgetsLedgerListViewport.rows({
    super.key,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    double bottomPadding = 0,
  }) : slivers = [
         SliverList.builder(
           itemCount: itemCount,
           itemBuilder: itemBuilder,
           addAutomaticKeepAlives: false,
         ),
         if (bottomPadding > 0)
           SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
       ];

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    scrollCacheExtent: const ScrollCacheExtent.pixels(240),
    slivers: slivers,
  );
}
