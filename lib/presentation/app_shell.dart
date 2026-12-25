import 'package:flutter/material.dart';

import '../state/auth_controller.dart';
import '../state/ledger_controller.dart';
import 'screens/activity_screen.dart';
import 'screens/add_expense_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/groups_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    this.authController,
  });

  final LedgerController controller;
  final AuthController? authController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final screens = [
          HomeScreen(
            controller: widget.controller,
            onOpenGroups: () => setState(() => _selectedIndex = 1),
            onOpenActivity: () => setState(() => _selectedIndex = 2),
          ),
          GroupsScreen(controller: widget.controller),
          ActivityScreen(controller: widget.controller),
          AnalyticsScreen(controller: widget.controller),
          SettingsScreen(
            controller: widget.controller,
            authController: widget.authController,
          ),
        ];

        return Scaffold(
          body: SafeArea(
            child: IndexedStack(
              index: _selectedIndex,
              children: screens,
            ),
          ),
          floatingActionButton: _selectedIndex == 4
              ? null
              : FloatingActionButton(
                  tooltip: 'Add expense',
                  onPressed: widget.controller.groups.isEmpty
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AddExpenseScreen(controller: widget.controller),
                            ),
                          ),
                  child: const Icon(Icons.add_rounded),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups_rounded),
                label: 'Groups',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Activity',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart_rounded),
                label: 'Insights',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
