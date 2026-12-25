import 'models.dart';

/// An account statement for a date range: opening balance, one line per
/// transaction, totals and closing balance.
class Statement {
  Statement({
    required this.from,
    required this.to,
    required this.openingBalance,
    required this.lines,
  });

  final DateTime from;
  final DateTime to;
  final double openingBalance;
  final List<Transaction> lines;

  double get totalIn =>
      lines.where((t) => t.amount > 0).fold(0.0, (s, t) => s + t.amount);

  double get totalOut =>
      lines.where((t) => t.amount < 0).fold(0.0, (s, t) => s - t.amount);

  double get closingBalance => openingBalance + totalIn - totalOut;
}

/// Statement for one calendar month, for example month 11 of 2026.
Statement monthlyStatement(Account account, int year, int month) {
  return statementFor(
      account, DateTime(year, month, 1), DateTime(year, month + 1, 0));
}

/// Builds the statement for [account] between [from] and [to], both
/// inclusive. Lines are ordered oldest first, like a printed statement.
Statement statementFor(Account account, DateTime from, DateTime to) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day + 1);
  var opening = 0.0;
  final lines = <Transaction>[];
  for (final t in account.transactions) {
    if (t.date.isBefore(start)) {
      opening += t.amount;
    } else if (t.date.isBefore(end)) {
      lines.add(t);
    }
  }
  lines.sort((a, b) => a.date.compareTo(b.date));
  return Statement(from: start, to: to, openingBalance: opening, lines: lines);
}

/// The lines whose description contains [query], ignoring case. An empty
/// query returns every line, so the search narrows the list without changing
/// the statement itself or its totals.
List<Transaction> matchingLines(Statement statement, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return statement.lines;
  return statement.lines
      .where((t) => t.description.toLowerCase().contains(needle))
      .toList();
}

/// What the lines a search matched add up to: how many there are, the money in
/// and the money out among them. The statement keeps its own totals for the
/// whole month; these say what the narrowed list comes to, so a search for one
/// payee can be read without adding the rows up by hand.
class MatchSummary {
  const MatchSummary({
    required this.count,
    required this.totalIn,
    required this.totalOut,
  });

  final int count;
  final double totalIn;
  final double totalOut;

  double get net => totalIn - totalOut;
}

MatchSummary matchSummary(List<Transaction> lines) {
  var totalIn = 0.0;
  var totalOut = 0.0;
  for (final t in lines) {
    if (t.amount > 0) {
      totalIn += t.amount;
    } else {
      totalOut -= t.amount;
    }
  }
  return MatchSummary(
    count: lines.length,
    totalIn: totalIn,
    totalOut: totalOut,
  );
}

/// What one calendar month came to: the money in and the money out of the
/// month that holds [on]. It is read from the account's own statement, so the
/// account screen and the statements tab can never disagree.
class MonthFigures {
  const MonthFigures({required this.monthIn, required this.monthOut});

  final double monthIn;
  final double monthOut;
}

MonthFigures monthFigures(Account account, DateTime on) {
  final statement = monthlyStatement(account, on.year, on.month);
  return MonthFigures(
    monthIn: statement.totalIn,
    monthOut: statement.totalOut,
  );
}

String formatStatement(Account account, Statement s) {
  final buffer = StringBuffer()
    ..writeln('Account statement')
    ..writeln('${account.number} - ${account.holder}')
    ..writeln('${_date(s.from)} to ${_date(s.to)}')
    ..writeln()
    ..writeln('Date        Description              Type          Amount    Balance')
    ..writeln('----------  -----------------------  -----------  --------  --------');
  if (s.lines.isEmpty) {
    buffer.writeln('No transactions in this period');
  }
  var balance = s.openingBalance;
  for (final t in s.lines) {
    balance += t.amount;
    buffer.writeln(
      '${_date(t.date)}  '
      '${t.description.padRight(23).substring(0, 23)}  '
      '${t.type.name.padRight(11)}  '
      '${t.amount.toStringAsFixed(2).padLeft(8)}  '
      '${balance.toStringAsFixed(2).padLeft(8)}',
    );
  }
  buffer
    ..writeln()
    ..writeln('Opening balance:  ${s.openingBalance.toStringAsFixed(2)}')
    ..writeln('Total in:         ${s.totalIn.toStringAsFixed(2)}')
    ..writeln('Total out:        ${s.totalOut.toStringAsFixed(2)}')
    ..writeln('Closing balance:  ${s.closingBalance.toStringAsFixed(2)}');
  return buffer.toString();
}

/// Money in and out per transaction type, for the summary at the bottom of
/// a statement. Outgoing amounts are positive.
Map<TxnType, double> totalsByType(Statement s) {
  final totals = <TxnType, double>{};
  for (final t in s.lines) {
    totals[t.type] = (totals[t.type] ?? 0) + t.amount.abs();
  }
  return totals;
}

/// The statement lines as CSV with a running balance, for a spreadsheet.
/// Descriptions are quoted because they can contain commas.
///
/// Pass [lines] to export a narrowed set, such as the lines a search matched.
/// The balance column is still the balance the line left in the month, so a
/// filtered export says where each of those transactions took the account,
/// not what a running total of the filtered rows would come to.
String statementCsv(Statement s, {List<Transaction>? lines}) {
  final wanted = lines ?? s.lines;
  final buffer = StringBuffer('date,description,type,amount,balance\n');
  var balance = s.openingBalance;
  for (final t in s.lines) {
    balance += t.amount;
    if (!wanted.contains(t)) continue;
    final description = '"${t.description.replaceAll('"', '""')}"';
    buffer.writeln('${_date(t.date)},$description,${t.type.name},'
        '${t.amount.toStringAsFixed(2)},${balance.toStringAsFixed(2)}');
  }
  return buffer.toString();
}

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// One calendar month against the month before it.
class MonthChange {
  const MonthChange({required this.thisMonth, required this.lastMonth});

  final MonthFigures thisMonth;
  final MonthFigures lastMonth;

  /// How much more or less came in this month than last.
  double get inChange => thisMonth.monthIn - lastMonth.monthIn;

  /// How much more or less went out this month than last.
  double get outChange => thisMonth.monthOut - lastMonth.monthOut;
}

/// This calendar month against the one before it, so a month that is heavier
/// or lighter than usual shows on the account screen instead of needing two
/// statements read side by side.
MonthChange monthChange(Account account, DateTime on) {
  final previous = DateTime(on.year, on.month - 1, 1);
  return MonthChange(
    thisMonth: monthFigures(account, on),
    lastMonth: monthFigures(account, previous),
  );
}

/// The biggest single line of a statement by size, or null when the month has
/// no line. It is what a reader looks at first when a month is heavier than
/// usual, and the figure the totals cannot point at.
Transaction? largestLine(Statement statement) {
  Transaction? best;
  for (final line in statement.lines) {
    if (best == null || line.amount.abs() > best.amount.abs()) best = line;
  }
  return best;
}
