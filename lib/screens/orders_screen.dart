import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';

/// Standing orders: the list, adding one, and running the ones that are due.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key, required this.state});

  final BankState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final orders = [...state.orders]
          ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
        final runDown = {
          for (final entry in orderRunDown(
              state.account, ordersDueWithin(orders, DateTime.now(), 30)))
            entry.order.id: entry,
        };
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Standing orders',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                OutlinedButton.icon(
                  onPressed: () => _run(context),
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Run due orders'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _add(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add order'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Builder(builder: (context) {
              final due = ordersDueWithin(orders, DateTime.now(), 30);
              final short = ordersShortfall(state.account, due);
              final firstShort = firstUncovered(orderRunDown(state.account, due));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    due.orders.isEmpty
                        ? 'Nothing due in the next 30 days'
                        : '${due.orders.length} '
                            '${due.orders.length == 1 ? 'order' : 'orders'} due in '
                            'the next 30 days, ${money(due.total)}'
                            '${short > 0 ? ' · short by ${money(short)}' : ' · covered by the balance'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    '${orders.length} '
                    '${orders.length == 1 ? 'order' : 'orders'}, '
                    '${money(ordersTotal(orders))} a month',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (ordersByPayee(orders).isNotEmpty)
                    Text(
                      'By payee: '
                      '${ordersByPayee(orders).take(3).map((row) => '${row.payee} ${money(row.amount)}').join(' · ')}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  if (pausedOrders(orders).count > 0)
                    Text(
                      '${pausedOrders(orders).count} '
                      '${pausedOrders(orders).count == 1 ? 'order is' : 'orders are'} '
                      'paused, ${money(pausedOrders(orders).amount)} not being paid',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  Builder(builder: (context) {
                    final preview =
                        state.service.previewStandingOrders(DateTime.now());
                    if (preview.isEmpty) {
                      return Text(
                        'Nothing is due yet, so running to today would pay '
                        'nothing.',
                        style: Theme.of(context).textTheme.bodySmall,
                      );
                    }
                    final paid = preview.where((run) => run.executed).length;
                    final skipped = preview.length - paid;
                    return Text(
                      'Running to today would pay $paid '
                      '${paid == 1 ? 'order' : 'orders'}'
                      '${skipped == 0 ? ' and skip none' : ' and skip $skipped'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    );
                  }),
                  if (firstShort != null)
                    Text(
                      'The balance runs out at ${firstShort.order.payee} on '
                      '${shortDate(firstShort.order.nextDue)}: '
                      '${money(firstShort.balanceAfter)} once it is paid.',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                              color: Theme.of(context).colorScheme.error),
                    ),
                ],
              );
            }),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('No standing orders yet.')),
              ),
            if (orders.isNotEmpty) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Orders CSV',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'One line per order with its amount, the day of the '
                        'month it is due on, its next due date and whether it '
                        'is paused, the balance left after it, and the total '
                        'of the orders on the last line, for a spreadsheet.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(
                              color:
                                  Theme.of(context).colorScheme.outlineVariant),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SelectableText(
                            ordersCsv(orders, asOf: DateTime.now(), balanceAfter: {
                              for (final entry in runDown.entries)
                                entry.key: entry.value.balanceAfter,
                            }, covered: {
                              for (final entry in runDown.entries)
                                entry.key: entry.value.covered,
                            }),
                            style: const TextStyle(
                                fontFamily: 'monospace', fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                                ClipboardData(
                                    text: ordersCsv(orders,
                                        asOf: DateTime.now(), balanceAfter: {
                                  for (final entry in runDown.entries)
                                    entry.key: entry.value.balanceAfter,
                                }, covered: {
                                  for (final entry in runDown.entries)
                                    entry.key: entry.value.covered,
                                })));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Orders CSV copied')),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Copy'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            for (final order in orders)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(order.payee),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.paused
                          ? 'Paused · due on day ${order.anchorDay} · next '
                              '${shortDate(order.nextDue)}'
                          : 'Due on day ${order.anchorDay} of each month · next '
                              '${shortDate(order.nextDue)}'),
                      if (runDown[order.id] != null)
                        Text(
                          '${money(runDown[order.id]!.balanceAfter)} left after '
                          'it${runDown[order.id]!.covered ? '' : ' · not covered'}',
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        money(order.amount),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      IconButton(
                        onPressed: () =>
                            state.setOrderPaused(order.id, !order.paused),
                        icon: Icon(order.paused
                            ? Icons.play_arrow
                            : Icons.pause_outlined),
                        tooltip: order.paused ? 'Resume' : 'Pause',
                      ),
                      IconButton(
                        onPressed: () => state.removeOrder(order.id),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remove',
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Running the orders pays every order whose due date has '
                  'arrived, oldest first. An order the balance cannot cover is '
                  'skipped and its next due date moves on by a month. An order '
                  'keeps the day of the month it was set for: in a month too '
                  'short to hold that day it falls on the last day, and the '
                  'month after returns to its own day.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _add(BuildContext context) async {
    final payee = TextEditingController();
    final amount = TextEditingController();
    var due = DateTime.now();
    String? error;
    final saved = await showDialog<StandingOrder>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('New standing order'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: payee,
                  decoration: const InputDecoration(labelText: 'Payee'),
                ),
                TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('First due ${shortDate(due)}'),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: due,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setLocal(() => due = picked);
                      },
                      child: const Text('Change'),
                    ),
                  ],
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(amount.text.trim());
                if (payee.text.trim().isEmpty) {
                  setLocal(() => error = 'Enter a payee.');
                  return;
                }
                if (value == null || value <= 0) {
                  setLocal(() => error = 'Enter an amount above zero.');
                  return;
                }
                Navigator.pop(
                  ctx,
                  StandingOrder(
                    id: state.nextOrderId(),
                    payee: payee.text.trim(),
                    amount: value,
                    nextDue: due,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != null) state.addOrder(saved);
  }

  Future<void> _run(BuildContext context) async {
    final asOf = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Run the orders due on or before',
    );
    if (asOf == null) return;
    final runs = state.runOrders(asOf);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Orders run to ${shortDate(asOf)}'),
        content: SizedBox(
          width: 460,
          child: runs.isEmpty
              ? const Text('No order was due on or before that date.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final run in runs)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          run.executed ? Icons.check_circle : Icons.block,
                          color: run.executed
                              ? Colors.green.shade700
                              : Theme.of(ctx).colorScheme.error,
                          size: 20,
                        ),
                        title: Text('${run.payee} · ${money(run.amount)}'),
                        subtitle: Text(
                          '${shortDate(run.due)} · '
                          '${run.executed ? 'paid' : 'skipped: ${run.reason}'}',
                        ),
                      ),
                  ],
                ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
