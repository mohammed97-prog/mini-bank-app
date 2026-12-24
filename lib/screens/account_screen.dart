import 'package:flutter/material.dart';

import '../app_state.dart';
import '../bank_service.dart';
import '../format.dart';
import '../models.dart';
import '../statement.dart';

/// The account: what is available to spend, the overdraft position and the
/// list of transactions, with a transfer dialog.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.state});

  final BankState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final account = state.account;
        final history = state.history;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account.number,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      money(account.available),
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      _nextOrderLine(state),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _monthLine(state),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text('Available to spend',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _figure(context, 'Balance',
                              money(account.balance)),
                        ),
                        Expanded(
                          child: _figure(context, 'Overdraft limit',
                              money(account.overdraftLimit)),
                        ),
                        Expanded(
                          child: _figure(context, 'Overdraft used',
                              money(account.overdraftUsed)),
                        ),
                        FilledButton.icon(
                          onPressed: () => _openTransfer(context),
                          icon: const Icon(Icons.send, size: 18),
                          label: const Text('Transfer'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => _openDeposit(context),
                          icon: const Icon(Icons.savings_outlined, size: 18),
                          label: const Text('Deposit'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Recent activity',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < history.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      title: Text(history[i].description),
                      subtitle: Text(
                          '${shortDate(history[i].date)} · ${history[i].type.name}'),
                      trailing: Text(
                        money(history[i].amount),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: history[i].amount < 0
                              ? Theme.of(context).colorScheme.error
                              : Colors.green.shade700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// What this calendar month has come to so far, in and out.
  String _monthLine(BankState state) {
    final now = DateTime.now();
    final figures = monthFigures(state.account, now);
    final change = monthChange(state.account, now);
    return 'This month: in ${money(figures.monthIn)}, '
        'out ${money(figures.monthOut)}'
        ' · last month: in ${money(change.lastMonth.monthIn)}, '
        'out ${money(change.lastMonth.monthOut)}';
  }

  /// The next order due, or a line saying there is none. Paused orders are
  /// left out because they are not paid until they resume.
  String _nextOrderLine(BankState state) {
    final now = DateTime.now();
    final order = nextOrder(state.orders, DateTime(now.year, now.month, now.day));
    if (order == null) return 'No standing order due';
    final away = daysUntil(order.nextDue, now);
    return 'Next order: ${order.payee} ${money(order.amount)} on '
        '${shortDate(order.nextDue)}'
        '${away == 0 ? ' (today)' : away == 1 ? ' (tomorrow)' : ' (in $away days)'}';
  }

  Widget _figure(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(value,
            style:
                theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Future<void> _openDeposit(BuildContext context) async {
    final amount = TextEditingController();
    String? error;
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Deposit'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(amount.text.trim());
                if (value == null || value <= 0) {
                  setLocal(() => error = 'Enter an amount above zero.');
                  return;
                }
                state.deposit(value);
                Navigator.pop(ctx, true);
              },
              child: const Text('Pay in'),
            ),
          ],
        ),
      ),
    );
    if (done == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Deposit paid in')));
    }
  }

  Future<void> _openTransfer(BuildContext context) async {
    final to = TextEditingController();
    final amount = TextEditingController();
    String? error;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Transfer'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: to,
                  decoration: const InputDecoration(labelText: 'Recipient'),
                ),
                TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(amount.text.trim());
                if (to.text.trim().isEmpty) {
                  setLocal(() => error = 'Enter a recipient.');
                  return;
                }
                if (value == null || value <= 0) {
                  setLocal(() => error = 'Enter an amount above zero.');
                  return;
                }
                try {
                  state.transfer(to.text.trim(), value);
                  Navigator.pop(ctx, true);
                } on InsufficientFunds catch (e) {
                  setLocal(() => error =
                      'Not enough money. Available ${money(e.available)}.');
                } on ArgumentError catch (e) {
                  setLocal(() => error = e.message.toString());
                }
              },
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Transfer sent')));
    }
  }
}
