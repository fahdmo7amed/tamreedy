import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../staff/staff_account_screen.dart';
import 'requests_board_screen.dart';

/// إطار الممرض: الطلبات / حسابي. مفيش أي حاجة تخص المشرف هنا.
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
        children: const <Widget>[
          RequestsBoardScreen(),
          StaffAccountScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int index) => setState(() => _index = index),
        height: 66,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox_rounded, color: AppColors.navy),
            label: 'الطلبات',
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
