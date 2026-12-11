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

  test('nextMonth clamps a short month and keeps the anchored day', () {
    expect(nextMonth(DateTime(2026, 1, 31)), DateTime(2026, 2, 28));
    expect(nextMonth(DateTime(2026, 12, 15)), DateTime(2027, 1, 15));
    expect(nextMonth(DateTime(2026, 2, 28), 31), DateTime(2026, 3, 31));
    expect(nextMonth(DateTime(2026, 3, 31), 31), DateTime(2026, 4, 30));
    expect(nextMonth(DateTime(2026, 4, 30), 31), DateTime(2026, 5, 31));
  });

  test('an order due on the 31st comes back to the 31st after February', () {
    final service = BankService(_account(10000));
    final order = StandingOrder(
        id: 'SO1', payee: 'Rent', amount: 1000, nextDue: DateTime(2026, 1, 31));
    service.standingOrders.add(order);
    expect(order.anchorDay, 31);

    service.runStandingOrders(DateTime(2026, 1, 31));
    expect(order.nextDue, DateTime(2026, 2, 28));

    service.runStandingOrders(DateTime(2026, 2, 28));
    expect(order.nextDue, DateTime(2026, 3, 31));

    service.runStandingOrders(DateTime(2026, 4, 30));
    expect(order.nextDue, DateTime(2026, 5, 31));
  });

  test('an order takes its anchor from its first due date unless given one', () {
    final fromDue = StandingOrder(
        id: 'SO1', payee: 'Rent', amount: 1000, nextDue: DateTime(2026, 1, 15));
    expect(fromDue.anchorDay, 15);
    final given = StandingOrder(
        id: 'SO2',
        payee: 'Rent',
        amount: 1000,
        nextDue: DateTime(2026, 2, 28),
        anchorDay: 31);
    expect(given.anchorDay, 31);
    expect(nextMonth(given.nextDue, given.anchorDay), DateTime(2026, 3, 31));
  });

  test('an anchor day outside the month is refused', () {
    expect(
        () => StandingOrder(
            id: 'SO1',
            payee: 'Rent',
            amount: 1000,
            nextDue: DateTime(2026, 1, 15),
            anchorDay: 32),
        throwsArgumentError);
  });
}
