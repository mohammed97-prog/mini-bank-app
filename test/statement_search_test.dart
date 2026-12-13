import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

Account account() => Account(
      number: 'EG00 1',
      holder: 'Demo User',
      transactions: [
        Transaction(
            id: 'T1',
            date: DateTime(2026, 11, 2),
            description: 'Salary',
            amount: 4200,
            type: TxnType.deposit),
        Transaction(
            id: 'T2',
            date: DateTime(2026, 11, 5),
            description: 'Rent payment',
            amount: -1200,
            type: TxnType.withdrawal),
        Transaction(
            id: 'T3',
            date: DateTime(2026, 11, 9),
            description: 'Transfer to savings',
            amount: -500,
            type: TxnType.transfer),
      ],
    );

void main() {
  test('an empty query keeps every line', () {
    final statement = monthlyStatement(account(), 2026, 11);
    expect(matchingLines(statement, ''), hasLength(3));
    expect(matchingLines(statement, '   '), hasLength(3));
  });

  test('the search matches part of the description and ignores case', () {
    final statement = monthlyStatement(account(), 2026, 11);
    final found = matchingLines(statement, 'RENT');
    expect(found.map((t) => t.description), ['Rent payment']);
  });

  test('a query that matches nothing returns no lines', () {
    final statement = monthlyStatement(account(), 2026, 11);
    expect(matchingLines(statement, 'insurance'), isEmpty);
  });

  test('the statement itself is unchanged by a search', () {
    final statement = monthlyStatement(account(), 2026, 11);
    matchingLines(statement, 'rent');
    expect(statement.lines, hasLength(3));
    expect(statement.totalIn, 4200);
    expect(statement.totalOut, 1700);
  });
}
