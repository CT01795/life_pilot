import 'package:life_pilot/utils/value_parser.dart';

enum LedgerAmountIssue { amount, points, proposalLimit }

/// Parsing and limits used by both the input feedback and the saved draft.
abstract final class ModelLedgerAmount {
  static num? accounting(String input) {
    final value = tryParseNumValue(input.replaceAll(',', ''));
    return value == null || !value.isFinite || value <= 0 ? null : value;
  }

  static int? points(String input) {
    final value = tryParseIntValue(input);
    return value == null || value <= 0 ? null : value;
  }

  static bool exceedsPointsProposalLimit(int value, bool positive) =>
      value > (positive ? 2147483647 : 2147483648);

  static LedgerAmountIssue? check(
    String input, {
    required bool isPoints,
    required bool positive,
    required bool proposal,
  }) {
    if (!isPoints) {
      return accounting(input) == null ? LedgerAmountIssue.amount : null;
    }
    final value = points(input);
    if (value == null) return LedgerAmountIssue.points;
    return proposal && exceedsPointsProposalLimit(value, positive)
        ? LedgerAmountIssue.proposalLimit
        : null;
  }
}
