import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../format.dart';
import '../interest.dart';
import '../statement.dart';

/// The monthly statement: lines with a running balance, totals, the interest
/// the month earns, and the statement as text and CSV.
class StatementsScreen extends StatefulWidget {
  const StatementsScreen({super.key, required this.state});

  final BankState state;

  @override
  State<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends State<StatementsScreen> {
  late int year = DateTime.now().year;
  late int month = DateTime.now().month;
  final TextEditingController rate = TextEditingController(text: '12');
  final TextEditingController overdraftRate =
      TextEditingController(text: '24');

  void _postInterest(InterestPosting posting) {
    final messenger = ScaffoldMessenger.of(context);
    try {
      widget.state.postInterest(posting);
      messenger.showSnackBar(
          SnackBar(content: Text('${posting.label} posted')));
    } on ArgumentError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message.toString())));
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _postOverdraft(OverdraftCharge charge) {
    final messenger = ScaffoldMessenger.of(context);
    try {
      widget.state.postOverdraftCharge(charge);
      messenger.showSnackBar(
          SnackBar(content: Text('${charge.label} charged')));
    } on ArgumentError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message.toString())));
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final statement =
            monthlyStatement(widget.state.account, year, month);
        final posting = monthlyInterest(
          widget.state.account,
          year,
          month,
          double.tryParse(rate.text.trim()) ?? 0,
        );
        final byType = totalsByType(statement);
        final posted = widget.state.interestPosted(posting);
        final charge = overdraftCharge(
          widget.state.account,
          year,
          month,
          double.tryParse(overdraftRate.text.trim()) ?? 0,
        );
        final charged = widget.state.overdraftChargePosted(charge);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: _previousMonth,
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Previous month',
                ),
                Text(monthLabel(year, month),
                    style: theme.textTheme.titleMedium),
                IconButton(
                  onPressed: _nextMonth,
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Next month',
                ),
                const Spacer(),
                Text('Opening ${money(statement.openingBalance)}'),
                const SizedBox(width: 16),
                Text(
                  'Closing ${money(statement.closingBalance)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 26,
                    columns: const [
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Description')),
                      DataColumn(label: Text('Type')),
                      DataColumn(label: Text('Amount'), numeric: true),
                      DataColumn(label: Text('Balance'), numeric: true),
                    ],
                    rows: _rows(statement),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _figure(theme, 'Total in',
                      money(statement.totalIn), Colors.green.shade700),
                ),
                Expanded(
                  child: _figure(theme, 'Total out',
                      money(statement.totalOut), theme.colorScheme.error),
                ),
                for (final entry in byType.entries)
                  Expanded(
                    child: _figure(theme, '${entry.key.name} total',
                        money(entry.value), null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Interest for the month',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Worked out on the lowest balance the account held in '
                      'the month. A month that dipped to zero or below earns '
                      'nothing.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 220,
                          child: TextField(
                            controller: rate,
                            decoration: const InputDecoration(
                              labelText: 'Rate % a year',
                              isDense: true,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Text('Lowest balance ${money(posting.minimumBalance)}'),
                        const SizedBox(width: 24),
                        Text(
                          'Interest ${money(posting.amount)}',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed:
                              posted ? null : () => _postInterest(posting),
                          icon: const Icon(Icons.savings_outlined),
                          label: Text(
                              posted ? 'Interest posted' : 'Post interest'),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            posted
                                ? 'On the account, dated the last day of the '
                                    'month.'
                                : 'Adds the interest to the account as a '
                                    'deposit on the last day of the month.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Overdraft interest for the month',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Charged on the days the account ended below zero: '
                      'those negative balances added up at the rate, over a '
                      '365 day year. A month that never went below zero is '
                      'not charged.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 220,
                          child: TextField(
                            controller: overdraftRate,
                            decoration: const InputDecoration(
                              labelText: 'Overdraft rate % a year',
                              isDense: true,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Text('${charge.daysOverdrawn} days overdrawn'),
                        const SizedBox(width: 24),
                        Text(
                          'Charge ${money(charge.amount)}',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: charge.charged && !charged
                              ? () => _postOverdraft(charge)
                              : null,
                          icon: const Icon(Icons.percent),
                          label: Text(charged
                              ? 'Charge posted'
                              : 'Charge overdraft interest'),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            charge.charged
                                ? (charged
                                    ? 'On the account as a fee dated the last '
                                        'day of the month.'
                                    : 'Adds the charge to the account as a fee '
                                        'on the last day of the month.')
                                : 'Nothing to charge for this month.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Block(
              title: 'Statement text',
              subtitle: 'The statement in the printed layout, ready to paste '
                  'into a document.',
              text: formatStatement(widget.state.account, statement),
              height: 200,
              copyLabel: 'Statement copied',
            ),
            const SizedBox(height: 16),
            _Block(
              title: 'Statement CSV',
              subtitle: 'One line per transaction with a running balance, for '
                  'a spreadsheet.',
              text: statementCsv(statement),
              height: 160,
              copyLabel: 'CSV copied',
            ),
          ],
        );
      },
    );
  }

  List<DataRow> _rows(Statement statement) {
    final rows = <DataRow>[];
    var balance = statement.openingBalance;
    for (final t in statement.lines) {
      balance += t.amount;
      rows.add(DataRow(cells: [
        DataCell(Text(shortDate(t.date))),
        DataCell(Text(t.description)),
        DataCell(Text(t.type.name)),
        DataCell(Text(money(t.amount))),
        DataCell(Text(money(balance))),
      ]));
    }
    if (rows.isEmpty) {
      rows.add(const DataRow(cells: [
        DataCell(Text('No transactions')),
        DataCell(Text('')),
        DataCell(Text('')),
        DataCell(Text('')),
        DataCell(Text('')),
      ]));
    }
    return rows;
  }

  Widget _figure(ThemeData theme, String label, String value, Color? color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }

  void _previousMonth() {
    setState(() {
      if (month == 1) {
        month = 12;
        year -= 1;
      } else {
        month -= 1;
      }
    });
  }

  void _nextMonth() {
    setState(() {
      if (month == 12) {
        month = 1;
        year += 1;
      } else {
        month += 1;
      }
    });
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.title,
    required this.subtitle,
    required this.text,
    required this.height,
    required this.copyLabel,
  });

  final String title;
  final String subtitle;
  final String text;
  final double height;
  final String copyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Container(
              height: height,
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SelectableText(
                    text,
                    style:
                        const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(copyLabel)));
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
