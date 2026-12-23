import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/models.dart';

void main() {
  BankService serviceWith(double balance, List<StandingOrder> orders) {
    final service = BankService(Account(
      number: '1',
      holder: 'Demo',
      transactions: [
        Transaction(
          id: 'T0',
          date: DateTime(2026, 12, 1),
          description: 'Opening',
          amount: balance,
          type: TxnType.deposit,
        ),
      ],
    ));
    service.standingOrders.addAll(orders);
    return service;
  }

  StandingOrder order(String id, double amount, DateTime due) =>
      StandingOrder(id: id, payee: id, amount: amount, nextDue: due);

  final asOf = DateTime(2026, 12, 21);

  test('the preview says which orders would be paid and which skipped', () {
    final service = serviceWith(1000, [
      order('Rent', 400, DateTime(2026, 12, 20)),
      order('School', 900, DateTime(2026, 12, 21)),
    ]);
    final preview = service.previewStandingOrders(asOf);
    expect(preview.length, 2);
    expect(preview.first.executed, isTrue);
    expect(preview.last.executed, isFalse);
    expect(preview.last.reason, 'insufficient funds');
  });

  test('the preview changes nothing', () {
    final service = serviceWith(1000, [order('Rent', 400, DateTime(2026, 12, 20))]);
    final before = service.account.balance;
    final dueBefore = service.standingOrders.single.nextDue;
    service.previewStandingOrders(asOf);
    expect(service.account.balance, before);
    expect(service.account.transactions.length, 1);
    expect(service.standingOrders.single.nextDue, dueBefore);
  });

  test('an order due twice before the date appears twice', () {
    final service = serviceWith(5000, [order('Rent', 100, DateTime(2026, 10, 20))]);
    final preview = service.previewStandingOrders(asOf);
    expect(preview.length, 3);
    expect(preview.every((run) => run.executed), isTrue);
  });

  test('a paused order is not in the preview', () {
    final service = serviceWith(1000, [
      order('Rent', 400, DateTime(2026, 12, 20))..paused = true,
    ]);
    expect(service.previewStandingOrders(asOf), isEmpty);
  });
}
