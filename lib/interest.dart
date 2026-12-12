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

/// What the bank charges for a month the account spent part of overdrawn.
///
/// The balance at the end of each day that ended below zero is added up and
/// priced at [annualRatePercent] over a 365 day year, which is how an
/// overdraft is charged: a month that never went below zero costs nothing, and
/// a day that dipped and was covered again by its last transaction is not
/// charged, because nothing was owed at the end of it.
class OverdraftCharge {
  const OverdraftCharge({
    required this.year,
    required this.month,
    required this.daysOverdrawn,
    required this.debitBalanceDays,
    required this.rate,
    required this.amount,
  });

  final int year;
  final int month;

  /// Days of the month that ended below zero.
  final int daysOverdrawn;

  /// Those negative balances added up, which is what the charge is worked out
  /// on.
  final double debitBalanceDays;
  final double rate;
  final double amount;

  bool get charged => amount > 0;

  String get label =>
      'Overdraft interest for $year-${month.toString().padLeft(2, '0')}';
}

/// The overdraft charge for one calendar month.
OverdraftCharge overdraftCharge(
    Account account, int year, int month, double annualRatePercent) {
  if (annualRatePercent < 0) {
    throw ArgumentError('Rate cannot be negative');
  }
  final statement = monthlyStatement(account, year, month);
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final lines = [...statement.lines]..sort((a, b) => a.date.compareTo(b.date));
  var balance = statement.openingBalance;
  var lineIndex = 0;
  var debitDays = 0.0;
  var daysOverdrawn = 0;
  for (var day = 1; day <= daysInMonth; day++) {
    while (lineIndex < lines.length && lines[lineIndex].date.day == day) {
      balance += lines[lineIndex].amount;
      lineIndex++;
    }
    if (balance < 0) {
      debitDays += -balance;
      daysOverdrawn++;
    }
  }
  final amount = debitDays * annualRatePercent / 100 / 365;
  return OverdraftCharge(
    year: year,
    month: month,
    daysOverdrawn: daysOverdrawn,
    debitBalanceDays: _round2(debitDays),
    rate: annualRatePercent,
    amount: _round2(amount),
  );
}

double _round2(double value) => (value * 100).roundToDouble() / 100;
