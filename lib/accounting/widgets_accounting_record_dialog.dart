import 'package:flutter/material.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/record_date_time.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/decimal_input_formatter.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<AccountingPreview?> showAccountingRecordDialog(
  BuildContext context,
  AccountingPreview record, {
  bool isNew = false,
  bool proposal = false,
  String? defaultCurrency,
  Future<void> Function(AccountingPreview record)? onSave,
  RouteViewScope? scope,
}) async {
  bool isIncome = record.value > 0;
  final valueController = TextEditingController(
    text: isNew ? '' : NumberFormat('#,##0.####').format(record.value.abs()),
  );
  final descController = TextEditingController(text: record.description);
  String currency = currencyList.contains(record.currency)
      ? record.currency!
      : (currencyList.contains(defaultCurrency)
            ? defaultCurrency!
            : currencyList.first);
  DateTime selectedDate = record.date ?? DateTime.now();
  String primaryCategory = record.primaryCategory;
  final secondaryController = TextEditingController(
    text: record.secondaryCategory ?? '',
  );
  final loc = AppLocalizations.of(context)!;

  String? validationError;
  String? quotaResource;
  bool saving = false;
  final route = protectedDialogRoute<AccountingPreview>(
    context: context,
    scope: scope,
    builder: (context) {
      // ✅ 使用 StatefulBuilder 來控制 dialog 內的狀態
      return StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: AlertDialog(
              title: Text(
                proposal
                    ? loc.ledgerSubmitProposal
                    : (isNew ? loc.manualEntry : loc.editRecord),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                          value: false,
                          icon: const Icon(Icons.remove_circle_outline),
                          label: Text(loc.eventExpense),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text(loc.eventIncome),
                        ),
                      ],
                      selected: {isIncome},
                      onSelectionChanged: (value) {
                        if (value.isEmpty) return;
                        setState(() {
                          isIncome = value.first;
                          final categories = isIncome
                              ? RecordCategories.accountingIncome
                              : RecordCategories.accountingExpense;
                          if (!categories.contains(primaryCategory) &&
                              primaryCategory != RecordCategories.reserved) {
                            primaryCategory = RecordCategories.uncategorized;
                          }
                        });
                      },
                    ),
                    Gaps.h8,
                    TextField(
                      controller: descController,
                      decoration: InputDecoration(labelText: loc.description),
                    ),
                    TextField(
                      controller: valueController,
                      decoration: InputDecoration(
                        labelText: loc.recordValue,
                        errorText: validationError,
                        errorMaxLines: 3,
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: const [DecimalInputFormatter()],
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today),
                      title: Text(loc.recordDate),
                      subtitle: Text(
                        DateFormat.yMd(
                          Localizations.localeOf(context).toString(),
                        ).format(selectedDate),
                      ),
                      onTap: () async {
                        final picked = await showScopedDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                        );
                        if (!context.mounted || picked == null) return;
                        setState(() {
                          selectedDate = replaceRecordDate(
                            selectedDate,
                            picked,
                          );
                        });
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.access_time),
                      title: Text(loc.recordTime),
                      subtitle: Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatTimeOfDay(TimeOfDay.fromDateTime(selectedDate)),
                      ),
                      onTap: () async {
                        final picked = await showScopedTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(selectedDate),
                        );
                        if (!context.mounted || picked == null) return;
                        setState(() {
                          selectedDate = replaceRecordTime(
                            selectedDate,
                            picked,
                          );
                        });
                      },
                    ),
                    DropdownButtonFormField<String>(
                      key: ValueKey(isIncome),
                      isExpanded: true,
                      initialValue:
                          <String>{
                            if (!proposal) RecordCategories.reserved,
                            ...(isIncome
                                ? RecordCategories.accountingIncome
                                : RecordCategories.accountingExpense),
                          }.contains(primaryCategory)
                          ? primaryCategory
                          : RecordCategories.uncategorized,
                      decoration: InputDecoration(
                        labelText: loc.recordPrimaryCategory,
                      ),
                      items:
                          <String>[
                                if (!proposal) RecordCategories.reserved,
                                ...(isIncome
                                    ? RecordCategories.accountingIncome
                                    : RecordCategories.accountingExpense),
                              ]
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Text(
                                    RecordCategories.label(loc, category),
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null) primaryCategory = value;
                      },
                    ),
                    TextField(
                      controller: secondaryController,
                      decoration: InputDecoration(
                        labelText: loc.recordSecondaryCategory,
                      ),
                    ),
                    DropdownButton<String>(
                      value: currency,
                      isExpanded: true,
                      items: currencyList
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            currency = val; // ✅ 正確更新幣別
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                if (quotaResource case final resource?)
                  QuotaHelpActions(resource: resource),
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(context, null),
                  child: Text(loc.cancel),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final v = tryParseNumValue(
                            valueController.text.replaceAll(',', ''),
                          );
                          if (v == null ||
                              !v.isFinite ||
                              v <= 0 ||
                              descController.text.trim().isEmpty) {
                            setState(
                              () => validationError = loc.recordInputInvalid,
                            );
                            return;
                          }
                          final updated = record.copyWith(
                            value: isIncome ? v : -v,
                            description: descController.text.trim(),
                            currency: currency,
                            date: selectedDate,
                            primaryCategory: primaryCategory,
                            secondaryCategory: secondaryController.text.trim(),
                          );
                          if (onSave != null) {
                            setState(() {
                              saving = true;
                              validationError = null;
                              quotaResource = null;
                            });
                            try {
                              await onSave(updated);
                            } catch (error) {
                              if (context.mounted) {
                                setState(() {
                                  saving = false;
                                  final message = subscriptionErrorMessage(
                                    loc,
                                    error,
                                  );
                                  quotaResource = cloudQuotaResource(error);
                                  validationError = message.isEmpty
                                      ? loc.unknownError
                                      : message;
                                });
                              }
                              return;
                            }
                          }
                          if (context.mounted) Navigator.pop(context, updated);
                        },
                  child: Text(proposal ? loc.ledgerSubmitProposal : loc.save),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  try {
    final result = await Navigator.of(context, rootNavigator: true).push(route);

    // ✅ 等待 Dialog 離場動畫結束，
    // 並且 Overlay entries 已經移除
    await route.completed;

    return result;
  } finally {
    valueController.dispose();
    descController.dispose();
    secondaryController.dispose();
  }
}
