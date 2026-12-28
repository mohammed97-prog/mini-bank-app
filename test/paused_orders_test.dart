import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, double amount, {bool paused = false}) =>
      StandingOrder(
        id: id,
        payee: id,
        amount: amount,
        nextDue: DateTime(2027, 1, 1),
        paused: paused,
      );

  test('the paused orders are counted and added up', () {
    final orders = [
      order('Rent', 1200),
      order('Gym', 600, paused: true),
      order('Club', 150, paused: true),
    ];
    final paused = pausedOrders(orders);
    expect(paused.count, 2);
    expect(paused.amount, 750);
  });

  test('no paused orders is nothing at all', () {
    final paused = pausedOrders([order('Rent', 1200)]);
    expect(paused.count, 0);
    expect(paused.amount, 0);
  });
}
