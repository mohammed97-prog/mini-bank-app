import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, double amount) => StandingOrder(
        id: id,
        payee: id,
        amount: amount,
        nextDue: DateTime(2027, 1, 1),
      );

  test('the orders total is what they come to each month', () {
    expect(ordersTotal([order('Rent', 1200), order('Gym', 600)]), 1800);
  });

  test('no orders is nothing a month', () {
    expect(ordersTotal([]), 0);
  });
}
