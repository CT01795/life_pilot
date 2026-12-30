import 'package:flutter/material.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/model_ledger_amount.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_editor.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<PointRecordPreview?> showPointRecordDialog(
  BuildContext context,
  PointRecordPreview record, {
  bool isNew = false,
  bool proposal = false,
  LedgerQuickEntryTarget? quickEntry,
  Future<void> Function(PointRecordPreview record)? onSave,
  RouteViewScope? scope,
}) => showLedgerRecordEditor<PointRecordPreview>(
  context,
  initial: (
    positive: record.value >= 0,
    value: isNew ? '' : record.value.abs().toString(),
    description: record.description,
    date: record.date ?? DateTime.now(),
    category: record.primaryCategory,
    secondary: record.secondaryCategory ?? '',
    currency: null,
  ),
  points: true,
  isNew: isNew,
  proposal: proposal,
  quickEntry: quickEntry,
  categories: (_) => RecordCategories.points,
  buildDraft: (input) {
    final value = ModelLedgerAmount.points(input.value);
    if (value == null ||
        (proposal &&
            ModelLedgerAmount.exceedsPointsProposalLimit(
              value,
              input.positive,
            ))) {
      return null;
    }
    return record.copyWith(
      value: input.positive ? value : -value,
      description: input.description,
      date: input.date,
      primaryCategory: input.category,
      secondaryCategory: input.secondary,
    );
  },
  onSave: onSave,
  scope: scope,
);
