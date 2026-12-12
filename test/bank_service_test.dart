import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  test('transfer reduces balance', () {
    final s = BankService.sample();
    final before = s.account.balance;
    s.transfer('Ali', 100);
    expect(s.account.balance, before - 100);
  });

  test('a transfer above what is available is rejected', () {
    final s = BankService.sample();
    // The sample account carries an overdraft limit, so what can be sent is
    // the balance plus that limit.
    expect(() => s.transfer('Ali', s.account.available + 1),
        throwsA(isA<InsufficientFunds>()));
  });

  test('a transfer inside the overdraft limit takes the balance below zero', () {
    final s = BankService.sample();
    s.transfer('Ali', s.account.balance + 500);
    expect(s.account.balance, -500);
    expect(s.account.overdraftUsed, 500);
  });

  test('history is newest first', () {
    final s = BankService.sample();
    final h = s.history();
    expect(h.first.date.isAfter(h.last.date), isTrue);
  });

  test('overdraft limit raises what can be spent', () {
    final s = BankService(Account(
        number: 'EG00 0001', holder: 'Demo User', overdraftLimit: 200));
    s.account.transactions.add(Transaction(
      id: 'T1',
      date: DateTime(2026, 5, 1),
      description: 'Salary',
      amount: 100,
      type: TxnType.deposit,
    ));
    expect(s.account.available, 300);
    s.transfer('Ali', 250);
    expect(s.account.balance, -150);
    expect(s.account.overdraftUsed, 150);
  });

  test('transfer beyond the overdraft limit is rejected', () {
    final s = BankService(Account(
        number: 'EG00 0001', holder: 'Demo User', overdraftLimit: 200));
    s.account.transactions.add(Transaction(
      id: 'T1',
      date: DateTime(2026, 5, 1),
      description: 'Salary',
      amount: 100,
      type: TxnType.deposit,
    ));
    expect(() => s.transfer('Ali', 301), throwsA(isA<InsufficientFunds>()));
  });

  test('a standing order may use the overdraft limit', () {
    final s = BankService(Account(
        number: 'EG00 0001', holder: 'Demo User', overdraftLimit: 100));
    s.account.transactions.add(Transaction(
      id: 'T1',
      date: DateTime(2026, 5, 1),
      description: 'Opening deposit',
      amount: 50,
      type: TxnType.deposit,
    ));
    s.standingOrders.add(StandingOrder(
      id: 'SO1',
      payee: 'Landlord',
      amount: 140,
      nextDue: DateTime(2026, 5, 5),
    ));
    final runs = s.runStandingOrders(DateTime(2026, 5, 5));
    expect(runs.single.executed, isTrue);
    expect(s.account.balance, -90);
    expect(s.account.overdraftUsed, 90);
  });


  test('deposit adds to the balance and the history', () {
    final s = BankService.sample();
    final before = s.account.balance;
    s.deposit(250);
    expect(s.account.balance, before + 250);
    expect(s.history().first.description, 'Cash deposit');
    expect(s.history().first.amount, 250);
  });

  test('deposit refuses an amount of zero or less', () {
    final s = BankService.sample();
    expect(() => s.deposit(0), throwsArgumentError);
    expect(() => s.deposit(-10), throwsArgumentError);
  });
}
