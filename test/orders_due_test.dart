import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, double amount, DateTime due,
          {bool paused = false}) =>
      StandingOrder(
          id: id, payee: id, amount: amount, nextDue: due, paused: paused);

  final asOf = DateTime(2026, 12, 18);

  test('the orders inside the window are counted and totalled', () {
    final due = ordersDueWithin([
      order('a', 1200, DateTime(2026, 12, 20)),
      order('b', 4500, DateTime(2027, 1, 5)),
      order('c', 900, DateTime(2027, 3, 1)),
    ], asOf, 30);
    expect(due.orders.map((o) => o.id), ['a', 'b']);
    expect(due.total, 5700);
  });

  test('the last day of the window is inside it', () {
    final due = ordersDueWithin(
        [order('edge', 100, DateTime(2027, 1, 17))], asOf, 30);
    expect(due.orders.length, 1);
  });

  test('a day past the window is outside it', () {
    final due = ordersDueWithin(
        [order('late', 100, DateTime(2027, 1, 18))], asOf, 30);
    expect(due.orders, isEmpty);
    expect(due.total, 0);
  });

  test('a paused order is left out of the window', () {
    final due = ordersDueWithin([
      order('paused', 1200, DateTime(2026, 12, 20), paused: true),
      order('open', 300, DateTime(2026, 12, 21)),
    ], asOf, 30);
    expect(due.orders.map((o) => o.id), ['open']);
    expect(due.total, 300);
  });

  test('the orders come back in due order', () {
    final due = ordersDueWithin([
      order('later', 100, DateTime(2027, 1, 10)),
      order('sooner', 100, DateTime(2026, 12, 25)),
    ], asOf, 30);
    expect(due.orders.map((o) => o.id), ['sooner', 'later']);
  });

  test('an empty list is zero', () {
    expect(ordersDueWithin([], asOf, 30).total, 0);
  });
}
