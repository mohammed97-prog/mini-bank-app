import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/interest.dart';
import 'package:mini_bank_app/models.dart';

Transaction txn(int day, double amount, {String id = 'T1'}) => Transaction(
      id: id,
      date: DateTime(2026, 11, day),
      description: 'Movement',
      amount: amount,
      type: amount >= 0 ? TxnType.deposit : TxnType.withdrawal,
    );

Account accountWith(List<Transaction> rows) => Account(
      number: 'EG00 1',
      holder: 'Demo User',
      transactions: rows,
    );

void main() {
  test('a month that never went below zero is not charged', () {
    final charge = overdraftCharge(accountWith([txn(1, 500)]), 2026, 11, 24);
    expect(charge.amount, 0);
    expect(charge.daysOverdrawn, 0);
    expect(charge.charged, isFalse);
  });

  test('the days ending below zero are added up and priced', () {
    // 100 in on the 1st, 600 out on the 2nd: 500 owed for the rest of the
    // month, which is 29 days in November.
    final account = accountWith([txn(1, 100), txn(2, -600)]);
    final charge = overdraftCharge(account, 2026, 11, 24);
    expect(charge.daysOverdrawn, 29);
    expect(charge.debitBalanceDays, closeTo(29 * 500, 0.01));
    expect(charge.amount, closeTo(29 * 500 * 24 / 100 / 365, 0.01));
  });

  test('a day that dips and is covered again is not charged', () {
    final account = accountWith([txn(1, 500), txn(2, -800), txn(2, 900)]);
    final charge = overdraftCharge(account, 2026, 11, 24);
    expect(charge.daysOverdrawn, 0);
    expect(charge.amount, 0);
  });

  test('a negative rate is refused', () {
    expect(() => overdraftCharge(accountWith([txn(1, 100)]), 2026, 11, -1),
        throwsArgumentError);
  });

  test('posting the charge puts a fee on the account for the last day', () {
    final service = BankService(accountWith([txn(1, 100), txn(2, -600)]));
    final charge = overdraftCharge(service.account, 2026, 11, 24);

    service.postOverdraftCharge(charge);

    final posted = service.history().first;
    expect(posted.amount, -charge.amount);
    expect(posted.type, TxnType.fee);
    expect(posted.date, DateTime(2026, 11, 30));
    expect(posted.description, 'Overdraft interest for 2026-11');
    expect(service.overdraftChargePosted(charge), isTrue);
  });

  test('the same month cannot be charged twice', () {
    final service = BankService(accountWith([txn(1, 100), txn(2, -600)]));
    final charge = overdraftCharge(service.account, 2026, 11, 24);
    service.postOverdraftCharge(charge);
    expect(() => service.postOverdraftCharge(charge), throwsStateError);
  });

  test('a month with nothing owed has nothing to post', () {
    final service = BankService(accountWith([txn(1, 500)]));
    final charge = overdraftCharge(service.account, 2026, 11, 24);
    expect(() => service.postOverdraftCharge(charge), throwsArgumentError);
  });
}
