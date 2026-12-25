import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

void main() {
  Transaction txn(String id, DateTime date, double amount) => Transaction(
        id: id,
        date: date,
        description: id,
        amount: amount,
        type: amount >= 0 ? TxnType.deposit : TxnType.withdrawal,
      );

  Account accountWith(List<Transaction> lines) =>
      Account(number: '1', holder: 'Demo', transactions: lines);

  test('the biggest line by size is found, in or out', () {
    final account = accountWith([
      txn('a', DateTime(2026, 12, 2), 4200),
      txn('b', DateTime(2026, 12, 4), -4500),
      txn('c', DateTime(2026, 12, 9), -145.5),
    ]);
    final statement = monthlyStatement(account, 2026, 12);
    expect(largestLine(statement)!.description, 'b');
  });

  test('a month with no lines has no largest line', () {
    final statement = monthlyStatement(accountWith([]), 2026, 12);
    expect(largestLine(statement), isNull);
  });

  test('a line that nets to nothing still counts by its size', () {
    final account = accountWith([
      txn('a', DateTime(2026, 12, 2), 100),
      txn('b', DateTime(2026, 12, 3), -100),
      txn('c', DateTime(2026, 12, 4), 60),
    ]);
    final statement = monthlyStatement(account, 2026, 12);
    expect(largestLine(statement)!.description, 'a');
  });
}
