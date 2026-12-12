import 'package:flutter/foundation.dart';

import 'bank_service.dart';
import 'interest.dart';
import 'models.dart';

/// Holds the account the screens work on and tells them when it changes.
class BankState extends ChangeNotifier {
  final BankService service = BankService.sample();
  int _nextOrder = 1;

  BankState() {
    // One order so the list has something to show on a fresh start.
    final now = DateTime.now();
    service.standingOrders.add(StandingOrder(
      id: nextOrderId(),
      payee: 'Rent',
      amount: 1200,
      nextDue: DateTime(now.year, now.month, now.day + 3),
    ));
  }

  Account get account => service.account;

  List<Transaction> get history => service.history();

  List<StandingOrder> get orders => List.unmodifiable(service.standingOrders);

  String nextOrderId() => 'SO-${(_nextOrder++).toString().padLeft(2, '0')}';

  void transfer(String to, double amount) {
    service.transfer(to, amount);
    notifyListeners();
  }

  void deposit(double amount) {
    service.deposit(amount);
    notifyListeners();
  }

  /// Posts the interest for a month to the account.
  void postInterest(InterestPosting posting) {
    service.postInterest(posting);
    notifyListeners();
  }

  /// True when that month's interest is already on the account.
  bool interestPosted(InterestPosting posting) =>
      service.interestPosted(posting);

  /// Charges a month's overdraft interest to the account.
  void postOverdraftCharge(OverdraftCharge charge) {
    service.postOverdraftCharge(charge);
    notifyListeners();
  }

  /// True when that month's overdraft charge is already on the account.
  bool overdraftChargePosted(OverdraftCharge charge) =>
      service.overdraftChargePosted(charge);

  void addOrder(StandingOrder order) {
    service.standingOrders.add(order);
    notifyListeners();
  }

  /// Pauses or resumes a standing order.
  bool setOrderPaused(String id, bool paused) {
    final found = service.setOrderPaused(id, paused);
    notifyListeners();
    return found;
  }

  void removeOrder(String id) {
    service.standingOrders.removeWhere((order) => order.id == id);
    notifyListeners();
  }

  List<OrderRun> runOrders(DateTime asOf) {
    final runs = service.runStandingOrders(asOf);
    notifyListeners();
    return runs;
  }
}
