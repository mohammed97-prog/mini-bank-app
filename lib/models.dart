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

  Account({
    required this.number,
    required this.holder,
    List<Transaction>? transactions,
  }) : transactions = transactions ?? [];

  double get balance => transactions.fold(0, (sum, t) => sum + t.amount);
}
