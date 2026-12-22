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

  final account = Account(
    number: '1',
    holder: 'Demo',
    transactions: [
      txn('a', DateTime(2026, 11, 3), 1000),
      txn('b', DateTime(2026, 11, 9), -400),
      txn('c', DateTime(2026, 12, 2), 1500),
      txn('d', DateTime(2026, 12, 7), -250),
      txn('e', DateTime(2026, 12, 20), -150),
    ],
  );

  test('this month and last month are both reported', () {
    final change = monthChange(account, DateTime(2026, 12, 22));
    expect(change.thisMonth.monthIn, 1500);
    expect(change.thisMonth.monthOut, 400);
    expect(change.lastMonth.monthIn, 1000);
    expect(change.lastMonth.monthOut, 400);
  });

  test('the change is this month less last month', () {
    final change = monthChange(account, DateTime(2026, 12, 22));
    expect(change.inChange, 500);
    expect(change.outChange, 0);
  });

  test('a month with nothing in it reports zeros rather than failing', () {
    final change = monthChange(account, DateTime(2027, 2, 1));
    expect(change.thisMonth.monthIn, 0);
    expect(change.thisMonth.monthOut, 0);
    expect(change.lastMonth.monthIn, 0);
    expect(change.inChange, 0);
  });

  test('January compares against the December before it', () {
    final change = monthChange(account, DateTime(2027, 1, 5));
    expect(change.thisMonth.monthIn, 0);
    expect(change.lastMonth.monthIn, 1500);
    expect(change.inChange, -1500);
  });
}
