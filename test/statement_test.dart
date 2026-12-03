import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

Account _account() {
  return Account(number: 'EG00 1', holder: 'Demo User', transactions: [
    Transaction(
        id: 'T1',
        date: DateTime(2026, 10, 28),
        description: 'Old deposit',
        amount: 1000,
        type: TxnType.deposit),
    Transaction(
        id: 'T2',
        date: DateTime(2026, 11, 3),
        description: 'Salary',
        amount: 4200,
        type: TxnType.deposit),
    Transaction(
        id: 'T3',
        date: DateTime(2026, 11, 10),
        description: 'Rent',
        amount: -1200,
        type: TxnType.withdrawal),
    Transaction(
        id: 'T4',
        date: DateTime(2026, 12, 1),
        description: 'Later deposit',
        amount: 50,
        type: TxnType.deposit),
  ]);
}

void main() {
  test('statement covers only the requested range', () {
    final s = statementFor(
        _account(), DateTime(2026, 11, 1), DateTime(2026, 11, 30));
    expect(s.lines.map((t) => t.id), ['T2', 'T3']);
    expect(s.openingBalance, 1000);
  });

  test('totals and closing balance add up', () {
    final s = statementFor(
        _account(), DateTime(2026, 11, 1), DateTime(2026, 11, 30));
    expect(s.totalIn, 4200);
    expect(s.totalOut, 1200);
    expect(s.closingBalance, 4000);
  });

  test('empty range still reports the opening balance', () {
    final s = statementFor(
        _account(), DateTime(2026, 11, 15), DateTime(2026, 11, 20));
    expect(s.lines, isEmpty);
    expect(s.openingBalance, 4000);
    expect(s.closingBalance, 4000);
  });

  test('formatStatement prints header and totals', () {
    final account = _account();
    final s =
        statementFor(account, DateTime(2026, 11, 1), DateTime(2026, 11, 30));
    final text = formatStatement(account, s);
    expect(text, contains('Account statement'));
    expect(text, contains('EG00 1 - Demo User'));
    expect(text, contains('Salary'));
    expect(text, contains('Closing balance:  4000.00'));
  });

  test('monthlyStatement covers the whole month', () {
    final s = monthlyStatement(_account(), 2026, 11);
    expect(s.lines.map((t) => t.id), ['T2', 'T3']);
    expect(s.openingBalance, 1000);
    expect(s.closingBalance, 4000);
  });

  test('monthlyStatement works for December and February', () {
    final december = monthlyStatement(_account(), 2026, 12);
    expect(december.lines.map((t) => t.id), ['T4']);
    expect(december.openingBalance, 4000);
    expect(december.closingBalance, 4050);
    expect(monthlyStatement(_account(), 2026, 2).lines, isEmpty);
  });

  test('empty month prints a note instead of a bare table', () {
    final account = _account();
    final s = monthlyStatement(account, 2026, 2);
    expect(formatStatement(account, s),
        contains('No transactions in this period'));
  });

  test('statementCsv has a row per line with the running balance', () {
    final s = monthlyStatement(_account(), 2026, 11);
    final lines = statementCsv(s).trim().split('\n');
    expect(lines.length, 3);
    expect(lines.first, 'date,description,type,amount,balance');
    expect(lines[1], '2026-11-03,"Salary",deposit,4200.00,5200.00');
    expect(lines[2], '2026-11-10,"Rent",withdrawal,-1200.00,4000.00');
  });

  test('totalsByType adds up each transaction type', () {
    final s = monthlyStatement(_account(), 2026, 11);
    final totals = totalsByType(s);
    expect(totals[TxnType.deposit], 4200);
    expect(totals[TxnType.withdrawal], 1200);
    expect(totals.containsKey(TxnType.transfer), isFalse);
  });
}
