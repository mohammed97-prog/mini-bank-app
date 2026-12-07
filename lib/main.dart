import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/account_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/statements_screen.dart';

void main() => runApp(const MiniBankApp());

class MiniBankApp extends StatelessWidget {
  const MiniBankApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini Bank',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final BankState state = BankState();
  int index = 0;

  static const _tabs = ['account', 'orders', 'statements'];

  @override
  void initState() {
    super.initState();
    final tab = _tabs.indexOf(Uri.base.fragment);
    if (tab >= 0) index = tab;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(state.account.holder)),
      body: IndexedStack(
        index: index,
        children: [
          AccountScreen(state: state),
          OrdersScreen(state: state),
          StatementsScreen(state: state),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Account',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_repeat_outlined),
            selectedIcon: Icon(Icons.event_repeat),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Statements',
          ),
        ],
      ),
    );
  }
}
