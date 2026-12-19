import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  Account account({double balance = 2414.50, double limit = 0}) => Account(
        number: '1001',
        holder: 'Amal',
        overdraftLimit: limit,
        transactions: [
          Transaction(
              id: 'T1',
              date: DateTime(2026, 12, 1),
              description: 'Opening',
              type: TxnType.deposit,
              amount: balance),
        ],
      );

  StandingOrder order(String id, double amount, DateTime due) => StandingOrder(
      id: id, payee: id, amount: amount, nextDue: due);

  OrdersDue due(List<StandingOrder> orders) =>
      ordersDueWithin(orders, DateTime(2026, 12, 18), 30);

  test('orders inside the balance leave nothing short', () {
    final d = due([order('rent', 1200, DateTime(2026, 12, 21))]);
    expect(ordersShortfall(account(), d), 0);
  });

  test('orders beyond the balance are short by the difference', () {
    final d = due([order('rent', 3000, DateTime(2026, 12, 21))]);
    expect(ordersShortfall(account(), d), closeTo(585.50, 0.001));
  });

  test('the agreed limit counts towards covering them', () {
    final d = due([order('rent', 3000, DateTime(2026, 12, 21))]);
    expect(ordersShortfall(account(limit: 1000), d), 0);
  });

  test('the limit can still fall short', () {
    final d = due([order('rent', 4000, DateTime(2026, 12, 21))]);
    expect(ordersShortfall(account(limit: 1000), d), closeTo(585.50, 0.001));
  });

  test('nothing due is nothing short', () {
    expect(ordersShortfall(account(), due([])), 0);
  });
}
