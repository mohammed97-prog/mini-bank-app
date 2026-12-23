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
    final account = Account(number: 'EG00 1234 5678', holder: 'Demo User');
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

  /// What running the orders due on or before [asOf] would do, without doing
  /// it.
  ///
  /// The run itself takes the money out as it goes and moves each order's due
  /// date on, so an order later in the list is judged against a balance the
  /// earlier ones have already reduced. The preview walks a running balance
  /// for the same reason, which is why it cannot simply ask the account.
  List<OrderRun> previewStandingOrders(DateTime asOf) {
    final today = DateTime(asOf.year, asOf.month, asOf.day);
    final runs = <OrderRun>[];
    final dueDates = {
      for (final order in standingOrders) order.id: order.nextDue,
    };
    var available = account.available;
    final orders = [...standingOrders]
      ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
    for (final order in orders) {
      if (order.paused) continue;
      while (true) {
        final next = dueDates[order.id]!;
        final due = DateTime(next.year, next.month, next.day);
        if (due.isAfter(today)) break;
        final paid = order.amount > 0 && order.amount <= available;
        if (paid) available -= order.amount;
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
        dueDates[order.id] = nextMonth(due, order.anchorDay);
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
