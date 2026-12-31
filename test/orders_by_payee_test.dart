import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, double amount) => StandingOrder(
        id: id,
        payee: id,
        amount: amount,
        nextDue: DateTime(2027, 1, 1),
      );

  test('the payees come out biggest first', () {
    final rows = ordersByPayee([
      order('Gym', 600),
      order('Rent', 1200),
      order('School', 800),
    ]);
    expect(rows.map((r) => r.payee).toList(), ['Rent', 'School', 'Gym']);
    expect(rows.first.amount, 1200);
  });

  test('two orders to one payee are added up', () {
    final rows = ordersByPayee([order('Rent', 1200), order('Rent', 300)]);
    expect(rows.length, 1);
    expect(rows.first.amount, 1500);
  });

  test('no orders is no payees', () {
    expect(ordersByPayee([]), isEmpty);
  });
}
