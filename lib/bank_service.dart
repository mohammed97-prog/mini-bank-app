import 'interest.dart';
import 'models.dart';

class InsufficientFunds implements Exception {
  final double available;
  InsufficientFunds(this.available);

  @override
  String toString() => 'Insufficient funds (available: $available)';
}

/// One attempt at running a standing order, whether it went through or not.
class OrderRun {
  OrderRun({
    required this.orderId,
    required this.payee,
    required this.amount,
    required this.due,
    required this.executed,
    this.reason,
  });

  final String orderId;
  final String payee;
  final double amount;
  final DateTime due;
  final bool executed;

  /// Why the order did not run: 'insufficient funds' or 'invalid amount'.
  final String? reason;
}

/// In-memory service with mock data. No network or storage involved.
class BankService {
  final Account account;
  final List<StandingOrder> standingOrders = [];
  int _nextId = 100;

  BankService(this.account);

  factory BankService.sample() {
    final now = DateTime.now();
    // The demo account carries an agreed overdraft limit, so the account can
    // be taken below zero and the overdraft charge has something to work on.
    final account = Account(
      number: 'EG00 1234 5678',
      holder: 'Demo User',
      overdraftLimit: 2000,
    );
    final seed = [
      ('Salary', 4200.0, TxnType.deposit, 20),
      ('Rent', -1200.0, TxnType.withdrawal, 18),
      ('Groceries', -145.5, TxnType.withdrawal, 12),
      ('Transfer to savings', -500.0, TxnType.transfer, 7),
      ('Refund', 60.0, TxnType.deposit, 3),
    ];
    var i = 1;
    for (final s in seed) {
      account.transactions.add(Transaction(
        id: 'T${i++}',
        date: now.subtract(Duration(days: s.$4)),
        description: s.$1,
        amount: s.$2,
        type: s.$3,
      ));
    }
    return BankService(account);
  }

  /// Money paid in over the counter, added straight to the account.
  void deposit(double amount, {String description = 'Cash deposit'}) {
    if (amount <= 0) throw ArgumentError('Amount must be positive');
    account.transactions.add(Transaction(
      id: 'T${_nextId++}',
      date: DateTime.now(),
      description: description,
      amount: amount,
      type: TxnType.deposit,
    ));
  }

  /// Posts the interest worked out for a month as a deposit on the account,
  /// dated the last day of that month, the way a bank pays it.
  ///
  /// A month that earned nothing is refused, and so is a month whose interest
  /// is already on the account, so pressing the button twice cannot pay the
  /// same month twice.
  void postInterest(InterestPosting posting) {
    if (posting.amount <= 0) {
      throw ArgumentError('The month earned no interest, so there is nothing '
          'to post');
    }
    if (interestPosted(posting)) {
      throw StateError('${posting.label} is already on the account');
    }
    account.transactions.add(Transaction(
      id: 'T${_nextId++}',
      date: DateTime(posting.year, posting.month + 1, 0),
      description: posting.label,
      amount: posting.amount,
      type: TxnType.deposit,
    ));
  }

  /// Puts the overdraft charge for a month on the account as a fee dated the
  /// last day of the month.
  void postOverdraftCharge(OverdraftCharge charge) {
    if (charge.amount <= 0) {
      throw ArgumentError('The month was not overdrawn, so there is nothing '
          'to charge');
    }
    if (overdraftChargePosted(charge)) {
      throw StateError('${charge.label} is already on the account');
    }
    account.transactions.add(Transaction(
      id: 'T${_nextId++}',
      date: DateTime(charge.year, charge.month + 1, 0),
      description: charge.label,
      amount: -charge.amount,
      type: TxnType.fee,
    ));
  }

  /// True when the overdraft charge for that month is already on the account.
  bool overdraftChargePosted(OverdraftCharge charge) =>
      account.transactions.any((t) => t.description == charge.label);

  /// Pauses or resumes the order with [id]. Returns false when no order has
  /// that id.
  bool setOrderPaused(String id, bool paused) {
    for (final order in standingOrders) {
      if (order.id == id) {
        order.paused = paused;
        return true;
      }
    }
    return false;
  }

  /// True when the interest for that month is already on the account.
  bool interestPosted(InterestPosting posting) =>
      account.transactions.any((t) => t.description == posting.label);

  void transfer(String to, double amount) {
    if (amount <= 0) throw ArgumentError('Amount must be positive');
    if (amount > account.available) throw InsufficientFunds(account.available);
    account.transactions.add(Transaction(
      id: 'T${_nextId++}',
      date: DateTime.now(),
      description: 'Transfer to $to',
      amount: -amount,
      type: TxnType.transfer,
    ));
  }

  /// Runs every standing order due on or before [asOf], oldest due date
  /// first. An order the balance cannot cover is skipped and its next due
  /// date moves on by a month, so it is not retried in the same run. A paused
  /// order is left alone: nothing is paid and its due date does not move, so
  /// it is still due when it is resumed.
  List<OrderRun> runStandingOrders(DateTime asOf) {
    final today = DateTime(asOf.year, asOf.month, asOf.day);
    final runs = <OrderRun>[];
    final orders = [...standingOrders]
      ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
    for (final order in orders) {
      if (order.paused) continue;
      while (true) {
        final due = DateTime(
            order.nextDue.year, order.nextDue.month, order.nextDue.day);
        if (due.isAfter(today)) break;
        final paid = order.amount > 0 && order.amount <= account.available;
        if (paid) {
          account.transactions.add(Transaction(
            id: 'T${_nextId++}',
            date: due,
            description: 'Standing order to ${order.payee}',
            amount: -order.amount,
            type: TxnType.transfer,
          ));
        }
        runs.add(OrderRun(
          orderId: order.id,
          payee: order.payee,
          amount: order.amount,
          due: due,
          executed: paid,
          reason: paid
              ? null
              : order.amount <= 0
                  ? 'invalid amount'
                  : 'insufficient funds',
        ));
        order.nextDue = nextMonth(due, order.anchorDay);
      }
    }
    return runs;
  }

  List<Transaction> history() {
    final list = [...account.transactions];
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }
}

/// The same day next month, or the last day of that month when it is shorter.
///
/// Pass [anchorDay] to keep the day the order belongs to: an order anchored on
/// the 31st falls on 28 February and returns to 31 March, instead of drifting
/// to the 28th for the rest of its life.
DateTime nextMonth(DateTime d, [int? anchorDay]) {
  final day = anchorDay ?? d.day;
  final year = d.month == 12 ? d.year + 1 : d.year;
  final month = d.month == 12 ? 1 : d.month + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day > lastDay ? lastDay : day);
}
