enum TxnType { deposit, withdrawal, transfer, fee }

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
