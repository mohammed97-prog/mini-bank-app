import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/models.dart';

BankService serviceWith(double balance) {
  final account = Account(number: 'EG00 0003', holder: 'Demo User');
  if (balance > 0) {
    account.transactions.add(Transaction(
      id: 'T1',
      date: DateTime(2026, 12, 1),
      description: 'Opening',
      amount: balance,
      type: TxnType.deposit,
    ));
  }
  return BankService(account);
}

void main() {
  test('a paused order is not paid and its due date does not move', () {
    final service = serviceWith(5000);
    final order = StandingOrder(
      id: 'SO-01',
      payee: 'Rent',
      amount: 1200,
      nextDue: DateTime(2026, 12, 10),
    );
    service.standingOrders.add(order);

    expect(service.setOrderPaused('SO-01', true), isTrue);
    final runs = service.runStandingOrders(DateTime(2026, 12, 10));

    expect(runs, isEmpty);
    expect(service.account.balance, 5000);
    expect(order.nextDue, DateTime(2026, 12, 10));
  });

  test('resuming pays the order that came due while it was paused', () {
    final service = serviceWith(5000);
    final order = StandingOrder(
      id: 'SO-01',
      payee: 'Rent',
      amount: 1200,
      nextDue: DateTime(2026, 12, 10),
    );
    service.standingOrders.add(order);
    service.setOrderPaused('SO-01', true);
    service.runStandingOrders(DateTime(2026, 12, 10));

    service.setOrderPaused('SO-01', false);
    final runs = service.runStandingOrders(DateTime(2026, 12, 10));

    expect(runs.length, 1);
    expect(runs.single.executed, isTrue);
    expect(service.account.balance, 3800);
    expect(order.nextDue, DateTime(2027, 1, 10));
  });

  test('a paused order does not hold up the orders beside it', () {
    final service = serviceWith(5000);
    final paused = StandingOrder(
      id: 'SO-01',
      payee: 'Rent',
      amount: 1200,
      nextDue: DateTime(2026, 12, 10),
    );
    final active = StandingOrder(
      id: 'SO-02',
      payee: 'Insurance',
      amount: 300,
      nextDue: DateTime(2026, 12, 12),
    );
    service.standingOrders.addAll([paused, active]);
    service.setOrderPaused('SO-01', true);

    final runs = service.runStandingOrders(DateTime(2026, 12, 12));

    expect(runs.length, 1);
    expect(runs.single.orderId, 'SO-02');
    expect(service.account.balance, 4700);
  });

  test('pausing an order that is not there says so', () {
    final service = serviceWith(1000);
    expect(service.setOrderPaused('SO-99', true), isFalse);
  });

  test('an order added paused stays unpaid until it is resumed', () {
    final service = serviceWith(3000);
    final order = StandingOrder(
      id: 'SO-03',
      payee: 'Loan instalment',
      amount: 800,
      nextDue: DateTime(2026, 12, 9),
      paused: true,
    );
    service.standingOrders.add(order);

    expect(service.runStandingOrders(DateTime(2026, 12, 9)), isEmpty);
    expect(service.account.balance, 3000);
  });
}
