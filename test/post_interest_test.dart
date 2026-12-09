import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/interest.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

Account accountWith(List<(DateTime, double)> rows) {
  final account = Account(number: 'EG00 0002', holder: 'Demo User');
  var id = 1;
  for (final row in rows) {
    account.transactions.add(Transaction(
      id: 'T${id++}',
      date: row.$1,
      description: 'Opening',
      amount: row.$2,
      type: row.$2 >= 0 ? TxnType.deposit : TxnType.withdrawal,
    ));
  }
  return account;
}

void main() {
  test('posting the interest adds it to the balance and the history', () {
    final account = accountWith([(DateTime(2026, 11, 1), 1000.0)]);
    final service = BankService(account);
    final posting = monthlyInterest(account, 2026, 12, 12);
    expect(posting.amount, 10);

    service.postInterest(posting);

    expect(account.balance, 1010);
    expect(account.transactions.length, 2);
    expect(account.transactions.last.description, 'Interest for 2026-12');
    expect(account.transactions.last.amount, 10);
    expect(service.history().first.description, 'Interest for 2026-12');
  });

  test('the posted interest is dated the last day of the month', () {
    final account = accountWith([(DateTime(2026, 1, 1), 2400.0)]);
    final service = BankService(account);
    final posting = monthlyInterest(account, 2026, 2, 12);
    expect(posting.amount, 24);

    service.postInterest(posting);

    expect(account.transactions.last.date, DateTime(2026, 2, 28));
  });

  test('the posted interest shows in that month statement', () {
    final account = accountWith([(DateTime(2026, 11, 1), 1000.0)]);
    final service = BankService(account);
    service.postInterest(monthlyInterest(account, 2026, 12, 12));

    final statement = monthlyStatement(account, 2026, 12);
    expect(statement.lines.length, 1);
    expect(statement.openingBalance, 1000);
    expect(statement.totalIn, 10);
    expect(statement.closingBalance, 1010);
  });

  test('a month that earned nothing is refused', () {
    final account = accountWith([(DateTime(2026, 11, 1), -50.0)]);
    final service = BankService(account);
    final posting = monthlyInterest(account, 2026, 12, 12);
    expect(posting.amount, 0);

    expect(() => service.postInterest(posting), throwsArgumentError);
    expect(account.transactions.length, 1);
  });

  test('the same month cannot be posted twice', () {
    final account = accountWith([(DateTime(2026, 11, 1), 1000.0)]);
    final service = BankService(account);
    final posting = monthlyInterest(account, 2026, 12, 12);
    service.postInterest(posting);

    expect(service.interestPosted(posting), isTrue);
    expect(() => service.postInterest(posting), throwsStateError);
    expect(account.balance, 1010);
  });

  test('another month can still be posted', () {
    final account = accountWith([(DateTime(2026, 10, 1), 1000.0)]);
    final service = BankService(account);
    final november = monthlyInterest(account, 2026, 11, 12);
    final december = monthlyInterest(account, 2026, 12, 12);
    expect(november.amount, 10);
    expect(december.amount, 10);

    service.postInterest(november);

    expect(service.interestPosted(november), isTrue);
    expect(service.interestPosted(december), isFalse);
    expect(account.balance, 1010);
  });
}
