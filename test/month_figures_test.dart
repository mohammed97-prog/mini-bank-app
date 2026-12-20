import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

Account account() => Account(number: '1001', holder: 'Amal', transactions: [
      Transaction(
          id: 'T1',
          date: DateTime(2026, 10, 28),
          description: 'Old deposit',
          type: TxnType.deposit,
          amount: 1000),
      Transaction(
          id: 'T2',
          date: DateTime(2026, 11, 2),
          description: 'Salary',
          type: TxnType.deposit,
          amount: 5000),
      Transaction(
          id: 'T3',
          date: DateTime(2026, 11, 5),
          description: 'Rent',
          type: TxnType.transfer,
          amount: -1500),
      Transaction(
          id: 'T4',
          date: DateTime(2026, 11, 30),
          description: 'Groceries',
          type: TxnType.withdrawal,
          amount: -145.50),
      Transaction(
          id: 'T5',
          date: DateTime(2026, 12, 1),
          description: 'Next month',
          type: TxnType.deposit,
          amount: 200),
    ]);

void main() {
  test('only the month that holds the date is counted', () {
    final figures = monthFigures(account(), DateTime(2026, 11, 20));
    expect(figures.monthIn, 5000);
    expect(figures.monthOut, closeTo(1645.50, 0.001));
  });

  test('the last day of the month is inside it', () {
    final figures = monthFigures(account(), DateTime(2026, 11, 30));
    expect(figures.monthOut, closeTo(1645.50, 0.001));
  });

  test('another month gives its own figures', () {
    final december = monthFigures(account(), DateTime(2026, 12, 15));
    expect(december.monthIn, 200);
    expect(december.monthOut, 0);
  });

  test('a month with nothing in it is zero', () {
    final figures = monthFigures(account(), DateTime(2027, 1, 5));
    expect(figures.monthIn, 0);
    expect(figures.monthOut, 0);
  });
}
