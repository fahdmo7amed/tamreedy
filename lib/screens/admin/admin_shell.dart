import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/mint_background.dart';
import '../nurse/requests_board_screen.dart';
import '../staff/staff_account_screen.dart';
import 'admin_accounts_screen.dart';
import 'admin_control_screen.dart';
import 'admin_dashboard_screen.dart';
import 'team_screen.dart';

/// شاشة المشرف: الطلبات في كل المحافظات + إدارة الممرضين.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFEAF5F2),
      body: MintBackground(
        quiet: true,
        child: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('المشرف', style: Theme.of(context).textTheme.headlineMedium),
                        Text(
                          'كل الطلبات في كل المحافظات، وإدارة الممرضين',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: <Widget>[
                  AdminDashboardScreen(onOpenNurses: () => setState(() => _index = 2)),
                  const RequestsBoardScreen(adminMode: true, embedded: true),
                  const TeamScreen(),
                  const AdminAccountsScreen(),
                  const AdminControlScreen(embedded: true),
                  const StaffAccountScreen(adminMode: true),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int index) => setState(() => _index = index),
        height: 66,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: AppColors.navy),
            label: 'لوحة تحكم',
          ),
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox_rounded, color: AppColors.navy),
            label: 'الطلبات',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded, color: AppColors.navy),
            label: 'الفريق',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded, color: AppColors.navy),
            label: 'الحسابات',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            selectedIcon: Icon(Icons.tune_rounded, color: AppColors.navy),
            label: 'التحكم',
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
