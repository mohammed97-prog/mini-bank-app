import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, double amount, DateTime due) =>
      StandingOrder(id: id, payee: id, amount: amount, nextDue: due);

  final orders = [
    order('Rent', 1200, DateTime(2026, 12, 26)),
    order('School', 800, DateTime(2026, 12, 28)),
  ];

  test('without the balances the CSV is the five columns it always was', () {
    final lines = ordersCsv(orders).trim().split('\n');
    expect(lines.first, 'payee,amount,day_of_month,next_due,paused');
  });

  test('with the balances the file carries the balance after each order', () {
    final csv = ordersCsv(orders, balanceAfter: {
      'Rent': 1214.50,
      'School': 414.50,
    });
    final lines = csv.trim().split('\n');
    expect(lines.first, 'payee,amount,day_of_month,next_due,paused,balance_after');
    expect(lines[1].endsWith(',1214.50'), isTrue);
    expect(lines[2].endsWith(',414.50'), isTrue);
  });

  test('an order with no balance given is written as zero rather than blank',
      () {
    final csv = ordersCsv(orders, balanceAfter: {'Rent': 100.0});
    final lines = csv.trim().split('\n');
    expect(lines[1].endsWith(',100.00'), isTrue);
    expect(lines[2].endsWith(',0.00'), isTrue);
  });

  test('with the coverage the file says which order the balance covers', () {
    final csv = ordersCsv(orders, covered: {'Rent': true, 'School': false});
    final lines = csv.trim().split('\n');
    expect(lines.first.endsWith(',covered'), isTrue);
    expect(lines[1].endsWith(',covered'), isTrue);
    expect(lines[2].endsWith(',short'), isTrue);
  });

  test('an order with no coverage given is written as short', () {
    final csv = ordersCsv(orders, covered: {'Rent': true});
    final lines = csv.trim().split('\n');
    expect(lines[2].endsWith(',short'), isTrue);
  });

  test('with a date the file says how many days each order is away', () {
    final csv = ordersCsv(orders,
        asOf: DateTime(2026, 12, 20));
    final lines = csv.trim().split('\n');
    expect(lines.first.endsWith(',days_until_due'), isTrue);
    // Rent is due on 26 December, six days on.
    expect(lines[1].endsWith(',6'), isTrue);
    // School is due on 28 December, eight days on.
    expect(lines[2].endsWith(',8'), isTrue);
  });
}
