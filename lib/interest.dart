import 'models.dart';
import 'statement.dart';

/// Interest for one calendar month, worked out on the lowest balance the
/// account held that month.
class InterestPosting {
  const InterestPosting({
    required this.year,
    required this.month,
    required this.minimumBalance,
    required this.rate,
    required this.amount,
  });

  final int year;
  final int month;
  final double minimumBalance;
  final double rate;
  final double amount;

  String get label => 'Interest for $year-${month.toString().padLeft(2, '0')}';
}

/// Interest on the lowest balance of the month, the way most savings accounts
/// are priced. A month where the balance dipped to zero or below earns
/// nothing.
InterestPosting monthlyInterest(
    Account account, int year, int month, double annualRatePercent) {
  if (annualRatePercent < 0) {
    throw ArgumentError('Rate cannot be negative');
  }
  final statement = monthlyStatement(account, year, month);
  var balance = statement.openingBalance;
  var lowest = balance;
  for (final line in statement.lines) {
    balance += line.amount;
    if (balance < lowest) lowest = balance;
  }
  final earned = lowest > 0 ? lowest * annualRatePercent / 100 / 12 : 0.0;
  return InterestPosting(
    year: year,
    month: month,
    minimumBalance: lowest,
    rate: annualRatePercent,
    amount: (earned * 100).roundToDouble() / 100,
  );
}
