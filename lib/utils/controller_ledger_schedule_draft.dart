import 'package:flutter/material.dart' show TimeOfDay;
import 'package:life_pilot/utils/record_date_time.dart';

/// Date and time are independent edits to the same unsaved entry.
final class ControllerLedgerScheduleDraft {
  ControllerLedgerScheduleDraft(this._value);

  DateTime _value;
  DateTime get value => _value;

  void selectDate(DateTime date) => _value = replaceRecordDate(_value, date);

  void selectTime(TimeOfDay time) => _value = replaceRecordTime(_value, time);
}
