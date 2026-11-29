import 'package:flutter/material.dart';

import 'bank_service.dart';

void main() => runApp(const MiniBankApp());

class MiniBankApp extends StatelessWidget {
  const MiniBankApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini Bank',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final service = BankService.sample();

  Future<void> _openTransfer() async {
    final toCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Transfer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: toCtrl,
              decoration: const InputDecoration(labelText: 'Recipient'),
            ),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      service.transfer(toCtrl.text.trim(), double.parse(amountCtrl.text));
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = service.history();
    return Scaffold(
      appBar: AppBar(title: Text(service.account.holder)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openTransfer,
        icon: const Icon(Icons.send),
        label: const Text('Transfer'),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: ListTile(
              title: Text(service.account.number),
              subtitle: const Text('Current balance'),
              trailing: Text(
                service.account.balance.toStringAsFixed(2),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: history.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final t = history[i];
                return ListTile(
                  title: Text(t.description),
                  subtitle: Text(t.date.toIso8601String().substring(0, 10)),
                  trailing: Text(
                    t.amount.toStringAsFixed(2),
                    style: TextStyle(
                        color: t.amount < 0 ? Colors.red : Colors.green),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
