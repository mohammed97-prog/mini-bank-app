enum TxnType { deposit, withdrawal, transfer }

class Transaction {
  final String id;
  final DateTime date;
  final String description;
  final double amount; // negative for money going out
  final TxnType type;

  const Transaction({
    required this.id,
    required this.date,
    required this.description,
    required this.amount,
    required this.type,
  });
}

class Account {
  final String number;
  final String holder;
  final List<Transaction> transactions;

  /// How far the balance may go below zero, as agreed with the bank.
  /// Zero means the account cannot be overdrawn.
  final double overdraftLimit;

  Account({
    required this.number,
    required this.holder,
    List<Transaction>? transactions,
    this.overdraftLimit = 0,
  }) : transactions = transactions ?? [];

  double get balance => transactions.fold(0, (sum, t) => sum + t.amount);

  /// Balance plus the overdraft limit: what can still be spent.
  double get available => balance + overdraftLimit;

  /// Amount currently drawn from the overdraft, zero when in credit.
  double get overdraftUsed => balance < 0 ? -balance : 0;
}

/// A payment the bank makes for the customer on the same day every month,
/// like rent or a loan instalment.
class StandingOrder {
  StandingOrder({
    required this.id,
    required this.payee,
    required this.amount,
    required this.nextDue,
    this.paused = false,
    int? anchorDay,
  }) : anchorDay = anchorDay ?? nextDue.day {
    if (this.anchorDay < 1 || this.anchorDay > 31) {
      throw ArgumentError('Anchor day must be between 1 and 31');
    }
  }

  final String id;
  final String payee;

  /// Amount to pay, always positive.
  final double amount;

  /// The date the order is due next. Moved forward after each run.
  DateTime nextDue;

  /// A paused order stays in the list but is not paid while it is paused, and
  /// its next due date does not move on, so it is still due when it resumes.
  bool paused;

  /// Day of the month the order is due on. It is kept when a month is too
  /// short to hold it, so an order due on the 31st falls on 28 February and
  /// comes back to the 31st in March. Defaults to the day of the first due
  /// date.
  final int anchorDay;
}

/// The standing orders as CSV for a spreadsheet: payee, amount, the day of the
/// month it is anchored to, its next due date and whether it is paused. Payees
/// are quoted because a name can hold a comma. The list is written in due
/// order, which is the order the orders screen shows.
String ordersCsv(List<StandingOrder> orders,
    {Map<String, double>? balanceAfter, Map<String, bool>? covered,
    DateTime? asOf}) {
  final sorted = [...orders]..sort((a, b) => a.nextDue.compareTo(b.nextDue));
  final buffer = StringBuffer('payee,amount,day_of_month,next_due,paused'
      '${balanceAfter == null ? '' : ',balance_after'}'
      '${covered == null ? '' : ',covered'}'
      '${asOf == null ? '' : ',days_until_due'}\n');
  for (final order in sorted) {
    final payee = '"${order.payee.replaceAll('"', '""')}"';
    buffer.writeln('$payee,${order.amount.toStringAsFixed(2)},'
        '${order.anchorDay},${_csvDate(order.nextDue)},'
        '${order.paused ? 'yes' : 'no'}'
        '${balanceAfter == null ? '' : ',${(balanceAfter[order.id] ?? 0).toStringAsFixed(2)}'}'
        '${covered == null ? '' : ',${(covered[order.id] ?? false) ? 'covered' : 'short'}'}'
        '${asOf == null ? '' : ',${daysUntil(order.nextDue, asOf)}'}');
  }
  final total = sorted.fold(0.0, (sum, order) => sum + order.amount);
  buffer.writeln('TOTAL,${total.toStringAsFixed(2)},,,'
      '${balanceAfter == null ? '' : ','}'
      '${covered == null ? '' : ','}'
      '${asOf == null ? '' : ','}');
  return buffer.toString();
}

/// The orders that are paused, and what they come to, so the money the bank is
/// not paying is visible next to the money it is.
({int count, double amount}) pausedOrders(List<StandingOrder> orders) {
  final paused = orders.where((o) => o.paused).toList();
  return (
    count: paused.length,
    amount: paused.fold(0.0, (sum, o) => sum + o.amount),
  );
}

/// What each payee takes, biggest first, so a customer can see which payee the
/// money goes to rather than only how much leaves in total.
List<({String payee, double amount})> ordersByPayee(List<StandingOrder> orders) {
  final totals = <String, double>{};
  for (final order in orders) {
    totals[order.payee] = (totals[order.payee] ?? 0) + order.amount;
  }
  final rows = [
    for (final entry in totals.entries)
      (payee: entry.key, amount: entry.value),
  ];
  rows.sort((a, b) => b.amount.compareTo(a.amount));
  return rows;
}

/// What each payee takes as CSV, biggest first, so the figures can go into a
/// spreadsheet without being copied by hand.
String payeeCsv(List<StandingOrder> orders) {
  final buffer = StringBuffer('payee,amount\n');
  var total = 0.0;
  for (final row in ordersByPayee(orders)) {
    buffer.writeln('"${row.payee.replaceAll('"', '""')}",'
        '${row.amount.toStringAsFixed(2)}');
    total += row.amount;
  }
  buffer.writeln('TOTAL,${total.toStringAsFixed(2)}');
  return buffer.toString();
}

/// What every standing order comes to, which is the figure the customer pays
/// out each month whether or not it falls due in the window on screen.
double ordersTotal(List<StandingOrder> orders) =>
    orders.fold(0.0, (sum, order) => sum + order.amount);

String _csvDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The standing order that is due first on or after [asOf], ignoring paused
/// ones because they are not paid until they resume. Null when nothing is
/// due, so the account screen can say so rather than showing a stale date.
StandingOrder? nextOrder(List<StandingOrder> orders, DateTime asOf) {
  final day = DateTime(asOf.year, asOf.month, asOf.day);
  StandingOrder? best;
  for (final order in orders) {
    if (order.paused) continue;
    final due = DateTime(order.nextDue.year, order.nextDue.month, order.nextDue.day);
    if (due.isBefore(day)) continue;
    if (best == null || due.isBefore(best.nextDue)) best = order;
  }
  return best;
}

/// What the standing orders will take out over a window of days: the orders
/// due between [asOf] and that many days after it, and their total. Paused
/// orders are left out because they are not paid until they resume, and so
/// are orders whose date falls past the window.
class OrdersDue {
  const OrdersDue({required this.orders, required this.total});

  final List<StandingOrder> orders;
  final double total;
}

OrdersDue ordersDueWithin(
    List<StandingOrder> orders, DateTime asOf, int days) {
  final from = DateTime(asOf.year, asOf.month, asOf.day);
  final to = from.add(Duration(days: days));
  final due = <StandingOrder>[];
  var total = 0.0;
  for (final order in orders) {
    if (order.paused) continue;
    final when = DateTime(
        order.nextDue.year, order.nextDue.month, order.nextDue.day);
    if (when.isBefore(from) || when.isAfter(to)) continue;
    due.add(order);
    total += order.amount;
  }
  due.sort((a, b) => a.nextDue.compareTo(b.nextDue));
  return OrdersDue(orders: due, total: total);
}

/// What the orders in a window leave behind: the amount still short when the
/// account cannot cover them, zero when it can.
///
/// Coverage is measured against what the account can still spend, the balance
/// plus the agreed limit, which is the same rule the transfer dialog uses. A
/// salary that arrives before the orders are due is not counted, so this is
/// the cautious answer: can the account cover them as it stands today.
double ordersShortfall(Account account, OrdersDue due) {
  final short = due.total - account.available;
  return short > 0 ? short : 0;
}

/// One order in the run down of the balance: what the account is left with
/// once that order has been paid.
class OrderBalance {
  const OrderBalance({
    required this.order,
    required this.balanceAfter,
    required this.covered,
  });

  final StandingOrder order;

  /// The balance left after this order is paid, working down the window from
  /// the balance as it stands today.
  final double balanceAfter;

  /// False when paying this order takes the balance below the agreed limit,
  /// which is the order the bank would have to skip.
  final bool covered;
}

/// The orders in a window worked through in due order, each with the balance
/// left after it.
///
/// A single shortfall figure says the window cannot be covered; the run down
/// says which order breaks it, which is what the customer needs: everything up
/// to that order still gets paid. Paused orders are not in the window, so they
/// are not in the run down either.
List<OrderBalance> orderRunDown(Account account, OrdersDue due) {
  final floor = -account.overdraftLimit;
  var running = account.balance;
  final out = <OrderBalance>[];
  for (final order in due.orders) {
    running -= order.amount;
    out.add(OrderBalance(
      order: order,
      balanceAfter: running,
      covered: running >= floor,
    ));
  }
  return out;
}

/// The first order in a run down the account cannot cover, or null when it
/// covers every order in the window.
OrderBalance? firstUncovered(List<OrderBalance> runDown) {
  for (final entry in runDown) {
    if (!entry.covered) return entry;
  }
  return null;
}

/// How many days from [from] to [date], counting whole days and ignoring the
/// time of day: an order due tomorrow is one day away whether it is due at
/// midnight or late in the evening.
int daysUntil(DateTime date, DateTime from) {
  final a = DateTime(date.year, date.month, date.day);
  final b = DateTime(from.year, from.month, from.day);
  return a.difference(b).inDays;
}
