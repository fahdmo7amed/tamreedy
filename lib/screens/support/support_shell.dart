import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/mint_background.dart';
import '../staff/staff_account_screen.dart';
import 'support_requests_screen.dart';

/// شاشة خدمة العملاء: الطلبات + حسابي. مفيش أي قسم تاني.
class SupportShell extends StatefulWidget {
  const SupportShell({super.key});

  @override
  State<SupportShell> createState() => _SupportShellState();
}

class _SupportShellState extends State<SupportShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF5F2),
      body: MintBackground(
        quiet: true,
        child: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('خدمة العملاء', style: Theme.of(context).textTheme.headlineMedium),
                  Text(
                    'متابعة الطلبات والمرضى والممرضين',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: const <Widget>[
                  SupportRequestsScreen(),
                  StaffAccountScreen(supportMode: true),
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
