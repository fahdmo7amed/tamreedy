import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'client_account_screen.dart';
import 'client_home_screen.dart';
import 'client_orders_screen.dart';

/// إطار العميل: رئيسية / طلباتي / حسابي.
class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      ClientHomeScreen(onOpenOrders: () => _goTo(1)),
      const ClientOrdersScreen(),
      const ClientAccountScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.navy),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: AppColors.navy),
            label: 'طلباتي',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.navy),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }
}
