import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  Account accountWith(double balance, {double overdraftLimit = 0}) => Account(
        number: '1',
        holder: 'Demo',
        overdraftLimit: overdraftLimit,
        transactions: [
          Transaction(
            id: 'T1',
            date: DateTime(2026, 12, 1),
            description: 'Opening',
            amount: balance,
            type: TxnType.deposit,
          ),
        ],
      );

  StandingOrder order(String id, double amount, DateTime due) =>
      StandingOrder(id: id, payee: id, amount: amount, nextDue: due);

  final asOf = DateTime(2026, 12, 21);

  test('each order leaves the balance the one before it left behind', () {
    final orders = [
      order('Rent', 300, DateTime(2026, 12, 22)),
      order('School', 500, DateTime(2026, 12, 24)),
      order('Loan', 400, DateTime(2026, 12, 26)),
    ];
    final run = orderRunDown(
        accountWith(1000, overdraftLimit: 200),
        ordersDueWithin(orders, asOf, 30));
    expect(run.map((entry) => entry.balanceAfter).toList(), [700, 200, -200]);
    expect(run.every((entry) => entry.covered), isTrue);
    expect(firstUncovered(run), isNull);
  });

  test('the run down stops being covered at the order the limit cannot hold', () {
    final orders = [
      order('Rent', 300, DateTime(2026, 12, 22)),
      order('School', 500, DateTime(2026, 12, 24)),
      order('Loan', 700, DateTime(2026, 12, 26)),
    ];
    final run = orderRunDown(accountWith(1000), ordersDueWithin(orders, asOf, 30));
    expect(run.map((entry) => entry.covered).toList(), [true, true, false]);
    expect(firstUncovered(run)!.order.payee, 'Loan');
    expect(firstUncovered(run)!.balanceAfter, -500);
  });

  test('the agreed limit is what decides, not zero', () {
    final orders = [order('Rent', 1200, DateTime(2026, 12, 22))];
    final withLimit = orderRunDown(
        accountWith(1000, overdraftLimit: 200),
        ordersDueWithin(orders, asOf, 30));
    expect(withLimit.single.balanceAfter, -200);
    expect(withLimit.single.covered, isTrue);
    final without = orderRunDown(
        accountWith(1000), ordersDueWithin(orders, asOf, 30));
    expect(without.single.covered, isFalse);
  });

  test('a paused order is not in the run down', () {
    final orders = [
      order('Rent', 300, DateTime(2026, 12, 22)),
      order('Loan', 700, DateTime(2026, 12, 26))..paused = true,
    ];
    final run = orderRunDown(accountWith(1000), ordersDueWithin(orders, asOf, 30));
    expect(run.length, 1);
    expect(run.single.order.payee, 'Rent');
    expect(firstUncovered(run), isNull);
  });

  test('an order past the window is not in the run down', () {
    final orders = [
      order('Rent', 300, DateTime(2026, 12, 22)),
      order('Loan', 900, DateTime(2027, 3, 1)),
    ];
    final run = orderRunDown(accountWith(1000), ordersDueWithin(orders, asOf, 30));
    expect(run.length, 1);
  });
}
