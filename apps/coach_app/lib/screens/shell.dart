import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'dashboard_screen.dart';
import 'finance_screen.dart';
import 'library_screen.dart';

class CoachShell extends StatefulWidget {
  const CoachShell({super.key, this.api});
  final FormaApi? api;

  @override
  State<CoachShell> createState() => _CoachShellState();
}

class _CoachShellState extends State<CoachShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(api: widget.api),
      LibraryScreen(api: widget.api),
      FinanceScreen(api: widget.api),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: FormaColors.card,
        indicatorColor: FormaColors.emerald.withValues(alpha: 0.25),
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'المتدربين'),
          NavigationDestination(
              icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'التمارين'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'المالية'),
        ],
      ),
    );
  }
}
