import 'package:life_pilot/utils/text_normalization.dart';

/// This feature is private to one account. A general administrator grant is
/// not sufficient, and the cloud enforces the same boundary independently.
abstract final class FamilyHandbookAccess {
  static const account = 'minavi@alumni.nccu.edu.tw';

  static bool matchesAccount(String? value) => normalizeText(value) == account;
}
