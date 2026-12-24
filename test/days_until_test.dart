import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  test('a date later this week is that many days away', () {
    expect(daysUntil(DateTime(2026, 12, 26), DateTime(2026, 12, 23)), 3);
  });

  test('the same day is zero whatever the time', () {
    expect(
        daysUntil(DateTime(2026, 12, 23, 23, 30), DateTime(2026, 12, 23, 1)), 0);
  });

  test('a date already gone is negative', () {
    expect(daysUntil(DateTime(2026, 12, 20), DateTime(2026, 12, 23)), -3);
  });

  test('a month end is counted in days, not in months', () {
    expect(daysUntil(DateTime(2027, 1, 2), DateTime(2026, 12, 30)), 3);
  });
}
