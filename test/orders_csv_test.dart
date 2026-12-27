import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, String payee, double amount, DateTime due,
          {bool paused = false}) =>
      StandingOrder(
          id: id, payee: payee, amount: amount, nextDue: due, paused: paused);

  test('the CSV has a header and one line per order', () {
    final csv = ordersCsv([
      order('O1', 'Landlord', 4500, DateTime(2027, 1, 5)),
      order('O2', 'School', 3200, DateTime(2026, 12, 9)),
    ]);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'payee,amount,day_of_month,next_due,paused');
    expect(lines.length, 4);
    expect(lines.last, 'TOTAL,7700.00,,,');
  });

  test('the lines come out in due order, not in list order', () {
    final csv = ordersCsv([
      order('O1', 'Landlord', 4500, DateTime(2027, 1, 5)),
      order('O2', 'School', 3200, DateTime(2026, 12, 9)),
    ]);
    final lines = csv.trim().split('\n');
    expect(lines[1], startsWith('"School"'));
    expect(lines[2], startsWith('"Landlord"'));
  });

  test('a paused order says so', () {
    final csv = ordersCsv([
      order('O1', 'Gym', 600, DateTime(2027, 1, 1), paused: true),
    ]);
    expect(csv, contains(',yes'));
  });

  test('a payee with a comma is quoted', () {
    final csv = ordersCsv([
      order('O1', 'Smith, Jones and Co', 900, DateTime(2027, 1, 1)),
    ]);
    expect(csv, contains('"Smith, Jones and Co"'));
  });

  test('an empty list is the header and a zero total', () {
    expect(ordersCsv([]),
        'payee,amount,day_of_month,next_due,paused\nTOTAL,0.00,,,\n');
  });

  test('the last line is the total of the orders', () {
    final csv = ordersCsv([
      order('O1', 'Landlord', 4500, DateTime(2027, 1, 5)),
      order('O2', 'School', 3200, DateTime(2026, 12, 9)),
    ]);
    expect(csv.trim().split('\n').last, 'TOTAL,7700.00,,,');
  });

  test('the total line carries the balance column when the CSV has one', () {
    final csv = ordersCsv(
      [order('O1', 'Rent', 1200, DateTime(2026, 12, 29))],
      balanceAfter: {'O1': 1214.50},
    );
    final lines = csv.trim().split('\n');
    expect(lines.last, 'TOTAL,1200.00,,,,');
    expect(lines.last.split(',').length, 6);
  });
}
