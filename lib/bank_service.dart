import 'models.dart';

class InsufficientFunds implements Exception {
  final double available;
  InsufficientFunds(this.available);

  @override
  String toString() => 'Insufficient funds (available: $available)';
}

/// In-memory service with mock data. No network or storage involved.
class BankService {
  final Account account;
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

  void transfer(String to, double amount) {
    if (amount <= 0) throw ArgumentError('Amount must be positive');
    if (amount > account.balance) throw InsufficientFunds(account.balance);
    account.transactions.add(Transaction(
      id: 'T${_nextId++}',
      date: DateTime.now(),
      description: 'Transfer to $to',
      amount: -amount,
      type: TxnType.transfer,
    ));
  }

  List<Transaction> history() {
    final list = [...account.transactions];
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }
}
