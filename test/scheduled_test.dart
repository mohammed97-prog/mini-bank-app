import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/models.dart';

Account _account(double opening) => Account(
      number: 'EG00 2',
      holder: 'Demo User',
      transactions: [
        Transaction(
            id: 'T1',
            date: DateTime(2026, 11, 1),
            description: 'Salary',
            amount: opening,
            type: TxnType.deposit),
      ],
    );

void main() {
  test('a due order is paid on its due date', () {
    final service = BankService(_account(3000));
    service.standingOrders.add(StandingOrder(
        id: 'SO1', payee: 'Landlord', amount: 1200, nextDue: DateTime(2026, 11, 5)));

    final runs = service.runStandingOrders(DateTime(2026, 11, 10));

    expect(runs, hasLength(1));
    expect(runs.single.executed, isTrue);
    expect(runs.single.due, DateTime(2026, 11, 5));
    expect(service.account.balance, 1800);
    final last = service.history().first;
    expect(last.description, 'Standing order to Landlord');
    expect(last.date, DateTime(2026, 11, 5));
    expect(last.amount, -1200);
  });

  test('an order that is not due yet is left alone', () {
    final service = BankService(_account(3000));
    service.standingOrders.add(StandingOrder(
        id: 'SO1', payee: 'Landlord', amount: 1200, nextDue: DateTime(2026, 11, 20)));

    expect(service.runStandingOrders(DateTime(2026, 11, 10)), isEmpty);
    expect(service.account.balance, 3000);
  });

  test('an order the balance cannot cover is skipped and moved on', () {
    final service = BankService(_account(500));
    final order = StandingOrder(
        id: 'SO1', payee: 'Landlord', amount: 1200, nextDue: DateTime(2026, 11, 5));
    service.standingOrders.add(order);

    final runs = service.runStandingOrders(DateTime(2026, 11, 10));

    expect(runs.single.executed, isFalse);
    expect(runs.single.reason, 'insufficient funds');
    expect(service.account.balance, 500);
    expect(order.nextDue, DateTime(2026, 12, 5));
  });

  test('running again on the same day pays nothing twice', () {
    final service = BankService(_account(3000));
    service.standingOrders.add(StandingOrder(
        id: 'SO1', payee: 'Landlord', amount: 1200, nextDue: DateTime(2026, 11, 5)));

    service.runStandingOrders(DateTime(2026, 11, 10));
    expect(service.runStandingOrders(DateTime(2026, 11, 10)), isEmpty);
    expect(service.account.balance, 1800);
  });

  test('several missed months are all posted when a run catches up', () {
    final service = BankService(_account(5000));
    service.standingOrders.add(StandingOrder(
        id: 'SO1', payee: 'Landlord', amount: 1000, nextDue: DateTime(2026, 9, 30)));

    final runs = service.runStandingOrders(DateTime(2026, 11, 30));

    expect(runs.map((r) => r.due), [
      DateTime(2026, 9, 30),
      DateTime(2026, 10, 30),
      DateTime(2026, 11, 30),
    ]);
    expect(service.account.balance, 2000);
  });

  test('orders run oldest due date first', () {
    final service = BankService(_account(3000));
    service.standingOrders.addAll([
      StandingOrder(
          id: 'SO2', payee: 'Loan', amount: 300, nextDue: DateTime(2026, 11, 8)),
      StandingOrder(
          id: 'SO1', payee: 'Landlord', amount: 1200, nextDue: DateTime(2026, 11, 3)),
    ]);

    final runs = service.runStandingOrders(DateTime(2026, 11, 10));

    expect(runs.map((r) => r.orderId), ['SO1', 'SO2']);
  });

  test('nextMonth keeps the day and clamps at the end of short months', () {
    expect(nextMonth(DateTime(2026, 1, 31)), DateTime(2026, 2, 28));
    expect(nextMonth(DateTime(2026, 12, 15)), DateTime(2027, 1, 15));
    expect(nextMonth(DateTime(2026, 2, 28)), DateTime(2026, 3, 28));
  });
}
