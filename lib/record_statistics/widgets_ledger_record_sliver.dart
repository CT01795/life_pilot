import 'package:flutter/material.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_page_footer.dart';

Widget buildLedgerRecordSliver({
  required int recordCount,
  required IndexedWidgetBuilder recordBuilder,
  required LedgerAccountFooter footer,
  required VoidCallback onLoadMore,
}) => SliverList.builder(
  addAutomaticKeepAlives: false,
  itemCount: recordCount + (footer == LedgerAccountFooter.hidden ? 0 : 1),
  itemBuilder: (context, index) => index < recordCount
      ? recordBuilder(context, index)
      : WidgetsLedgerPageFooter(state: footer, onLoadMore: onLoadMore),
);
