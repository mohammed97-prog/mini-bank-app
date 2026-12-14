import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

void main() {
  final account = Account(
    number: '1001',
    holder: 'Amal',
    transactions: [
      Transaction(
          id: 'T1',
          date: DateTime(2026, 11, 2),
          description: 'Salary',
          type: TxnType.deposit,
          amount: 5000),
      Transaction(
          id: 'T2',
          date: DateTime(2026, 11, 5),
          description: 'Rent',
          type: TxnType.transfer,
          amount: -1500),
      Transaction(
          id: 'T3',
          date: DateTime(2026, 11, 9),
          description: 'Rent top up',
          type: TxnType.transfer,
          amount: -250),
      Transaction(
          id: 'T4',
          date: DateTime(2026, 11, 20),
          description: 'Cash withdrawal',
          type: TxnType.withdrawal,
          amount: -300),
    ],
  );

  test('the matched lines are summed on their own', () {
    final statement = monthlyStatement(account, 2026, 11);
    final matches = matchingLines(statement, 'rent');
    final summary = matchSummary(matches);
    expect(summary.count, 2);
    expect(summary.totalIn, 0);
    expect(summary.totalOut, 1750);
    expect(summary.net, -1750);
  });

  test('the statement totals are not changed by a search', () {
    final statement = monthlyStatement(account, 2026, 11);
    matchingLines(statement, 'rent');
    expect(statement.totalIn, 5000);
    expect(statement.totalOut, 2050);
    expect(statement.closingBalance, 2950);
  });

  test('an empty search counts every line in the month', () {
    final statement = monthlyStatement(account, 2026, 11);
    final summary = matchSummary(matchingLines(statement, ''));
    expect(summary.count, 4);
    expect(summary.totalIn, 5000);
    expect(summary.totalOut, 2050);
  });

  test('a search that matches nothing sums to zero', () {
    final statement = monthlyStatement(account, 2026, 11);
    final summary = matchSummary(matchingLines(statement, 'nothing like this'));
    expect(summary.count, 0);
    expect(summary.totalIn, 0);
    expect(summary.totalOut, 0);
  });
}
