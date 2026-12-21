import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';

void main() {
  test('home draft keeps direction and main category only', () {
    final day = DateTime(2026, 12, 4);
    final previous = {
      'value': -350,
      'currency': 'USD',
      'primary_category': 'food',
      'group': 'personal',
      'description': 'old description',
      'date': '2024-01-02',
    };
    final accounting = ModelRecordEntryDefaults.homeAccountingDraft(
      ModelRecordEntryDefaults.accountingDirectionAndCategory(previous),
      date: day,
      currency: 'TWD',
    );
    expect(accounting.value, -1);
    expect(accounting.currency, 'TWD');
    expect(accounting.primaryCategory, 'food');
    expect(accounting.secondaryCategory, isNull);
    expect(accounting.description, isEmpty);
    expect(accounting.date, day);
    final points = ModelRecordEntryDefaults.homePointsDraft(
      ModelRecordEntryDefaults.pointDirectionAndCategory(previous),
      date: day,
    );
    expect(points.value, -1);
    expect(points.primaryCategory, 'food');
    expect(points.secondaryCategory, isNull);
    expect(points.date, day);
  });

  test('manual drafts share blank defaults and preserve the selected date', () {
    final date = DateTime(2026, 8, 28, 13, 30);
    final expense = ModelRecordEntryDefaults.accountingDraft(
      date: date,
      currency: 'JPY',
    );
    expect(expense.value, -1);
    expect(expense.currency, 'JPY');
    expect(expense.date, date);
    expect(expense.primaryCategory, 'uncategorized');
    final points = ModelRecordEntryDefaults.pointDraft(
      date: date,
      description: 'Linked event',
      eventId: 'event',
      value: -3,
      primaryCategory: 'custom',
      secondaryCategory: 'group',
    );
    expect(points.value, -3);
    expect(points.primaryCategory, 'custom');
    expect(points.secondaryCategory, 'group');
    expect(points.date, date);
    expect(points.eventId, 'event');
  });
  test('no latest detail leaves the caller default untouched', () {
    expect(
      ModelRecordEntryDefaults.accountingDirectionAndCategory(null),
      isNull,
    );
    expect(ModelRecordEntryDefaults.pointDirectionAndCategory(null), isNull);
  });
  test('zero retains distinct accounting and point direction rules', () {
    expect(
      ModelRecordEntryDefaults.accountingDirectionAndCategory({'value': 0}),
      (false, 'uncategorized'),
    );
    expect(ModelRecordEntryDefaults.pointDirectionAndCategory({'value': 0}), (
      true,
      'uncategorized',
    ));
  });
  test('fractional numbers and text retain signs and categories', () {
    for (final value in [-0.0001, '-23.4567', 23.4567, '0.0001']) {
      final expected = num.parse(value.toString()) > 0;
      final row = {'value': value, 'primary_category': 'food'};
      expect(ModelRecordEntryDefaults.accountingDirectionAndCategory(row), (
        expected,
        'food',
      ));
      expect(ModelRecordEntryDefaults.pointDirectionAndCategory(row), (
        expected,
        'food',
      ));
    }
  });
  test('missing or malformed values keep previous zero fallback', () {
    for (final value in [null, 'bad']) {
      expect(
        ModelRecordEntryDefaults.accountingDirectionAndCategory({
          'value': value,
        }),
        (false, 'uncategorized'),
      );
      expect(
        ModelRecordEntryDefaults.pointDirectionAndCategory({'value': value}),
        (true, 'uncategorized'),
      );
    }
  });
  test('an explicitly empty category is not silently replaced', () {
    expect(
      ModelRecordEntryDefaults.accountingDirectionAndCategory({
        'value': 2,
        'primary_category': '',
      }),
      (true, ''),
    );
  });
}
