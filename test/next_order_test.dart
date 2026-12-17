import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  StandingOrder order(String id, DateTime due, {bool paused = false}) =>
      StandingOrder(
          id: id, payee: id, amount: 100, nextDue: due, paused: paused);

  final asOf = DateTime(2026, 12, 17);

  test('the earliest order still to come is the next one', () {
    final next = nextOrder([
      order('late', DateTime(2027, 1, 5)),
      order('soon', DateTime(2026, 12, 19)),
    ], asOf);
    expect(next?.id, 'soon');
  });

  test('an order due today is still the next one', () {
    final next = nextOrder([order('today', DateTime(2026, 12, 17))], asOf);
    expect(next?.id, 'today');
  });

  test('a paused order is skipped', () {
    final next = nextOrder([
      order('paused', DateTime(2026, 12, 18), paused: true),
      order('open', DateTime(2026, 12, 25)),
    ], asOf);
    expect(next?.id, 'open');
  });

  test('nothing due gives null', () {
    expect(nextOrder([], asOf), isNull);
    expect(
        nextOrder([order('past', DateTime(2026, 12, 1))], asOf), isNull);
    expect(
        nextOrder([order('paused', DateTime(2026, 12, 20), paused: true)], asOf),
        isNull);
  });
}
