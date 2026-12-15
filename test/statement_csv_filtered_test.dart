import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

Account account() => Account(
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
      ],
    );

void main() {
  test('the filtered CSV holds only the matched lines', () {
    final statement = monthlyStatement(account(), 2026, 11);
    final matches = matchingLines(statement, 'rent');
    final csv = statementCsv(statement, lines: matches);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'date,description,type,amount,balance');
    expect(lines.length, 3);
    expect(lines[1], contains('Rent'));
    expect(lines[1], isNot(contains('Salary')));
  });

  test('the balance column is the month balance, not a filtered running total',
      () {
    final statement = monthlyStatement(account(), 2026, 11);
    final matches = matchingLines(statement, 'rent');
    final lines = statementCsv(statement, lines: matches).trim().split('\n');
    // After the rent the account stands at 3500.00, after the top up 3250.00.
    expect(lines[1].endsWith('3500.00'), isTrue);
    expect(lines[2].endsWith('3250.00'), isTrue);
  });

  test('without a filter the whole month is exported', () {
    final statement = monthlyStatement(account(), 2026, 11);
    final lines = statementCsv(statement).trim().split('\n');
    expect(lines.length, 4);
  });
}
