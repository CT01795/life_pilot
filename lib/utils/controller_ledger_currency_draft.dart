import 'package:life_pilot/utils/const.dart';

/// Currency changes affect only the entry draft, never the amount or account.
final class ControllerLedgerCurrencyDraft {
  ControllerLedgerCurrencyDraft(
    this._currency, {
    required this.accountCurrency,
  });

  String? _currency;
  final String? accountCurrency;
  String? get currency => _currency;

  bool select(String code) {
    if (_currency == null ||
        _currency == code ||
        !currencyList.contains(code)) {
      return false;
    }
    _currency = code;
    return true;
  }

  static List<String> matchingCodes(String input) {
    final query = input.trim().toUpperCase();
    return [
      for (final code in currencyList)
        if (code.contains(query)) code,
    ];
  }
}
