import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'nurse_account_screen.dart';
import 'nurse_earnings_screen.dart';
import 'nurse_home_screen.dart';
import 'requests_board_screen.dart';

/// إطار الممرض: رئيسية / الأرباح / حسابي.
class NurseShell extends StatefulWidget {
  const NurseShell({super.key});

  @override
  State<NurseShell> createState() => _NurseShellState();
}

class _NurseShellState extends State<NurseShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          NurseHomeScreen(onOpenEarnings: () => setState(() => _index = 2)),
          const RequestsBoardScreen(),
          const NurseEarningsScreen(),
          const NurseAccountScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int index) => setState(() => _index = index),
        height: 66,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.work_outline_rounded),
            selectedIcon: Icon(Icons.work_rounded, color: AppColors.navy),
            label: 'الشغل',
          ),
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox_rounded, color: AppColors.navy),
            label: 'الطلبات',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded, color: AppColors.navy),
            label: 'الأرباح',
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
