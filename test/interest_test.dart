import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/interest.dart';
import 'package:mini_bank_app/models.dart';

Account accountWith(List<(DateTime, double)> rows) {
  final account = Account(number: 'EG00 0002', holder: 'Demo User');
  var id = 1;
  for (final row in rows) {
    account.transactions.add(Transaction(
      id: 'T${id++}',
      date: row.$1,
      description: 'Entry',
      amount: row.$2,
      type: row.$2 >= 0 ? TxnType.deposit : TxnType.withdrawal,
    ));
  }
  return account;
}

void main() {
  test('interest is charged on the lowest balance of the month', () {
    final account = accountWith([
      (DateTime(2026, 4, 20), 10000),
      (DateTime(2026, 5, 10), -4000),
      (DateTime(2026, 5, 20), 2000),
    ]);
    final posting = monthlyInterest(account, 2026, 5, 12);
    expect(posting.minimumBalance, 6000);
    expect(posting.amount, 60);
    expect(posting.label, 'Interest for 2026-05');
  });

  test('the opening balance counts when nothing else happens', () {
    final account = accountWith([(DateTime(2026, 4, 1), 1200)]);
    final posting = monthlyInterest(account, 2026, 5, 12);
    expect(posting.minimumBalance, 1200);
    expect(posting.amount, 12);
  });

  test('a month that went overdrawn earns nothing', () {
    final account = accountWith([
      (DateTime(2026, 5, 1), 500),
      (DateTime(2026, 5, 3), -800),
      (DateTime(2026, 5, 9), 3000),
    ]);
    final posting = monthlyInterest(account, 2026, 5, 12);
    expect(posting.minimumBalance, -300);
    expect(posting.amount, 0);
  });

  test('a negative rate is rejected', () {
    final account = accountWith([(DateTime(2026, 5, 1), 100)]);
    expect(() => monthlyInterest(account, 2026, 5, -1), throwsArgumentError);
  });
}
