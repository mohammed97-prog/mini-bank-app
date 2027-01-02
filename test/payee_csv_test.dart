import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, double amount) => StandingOrder(
        id: id,
        payee: id,
        amount: amount,
        nextDue: DateTime(2027, 1, 1),
      );

  test('the payee CSV has a header, a line per payee and a total', () {
    final lines = payeeCsv([order('Gym', 600), order('Rent', 1200)])
        .trim()
        .split('\n');
    expect(lines.first, 'payee,amount');
    expect(lines[1], '"Rent",1200.00');
    expect(lines[2], '"Gym",600.00');
    expect(lines.last, 'TOTAL,1800.00');
  });

  test('a payee with a comma stays one field', () {
    expect(payeeCsv([order('Smith, Jones', 500)]),
        contains('"Smith, Jones",500.00'));
  });
}
