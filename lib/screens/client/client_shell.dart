import 'package:flutter/material.dart';

import '../../config/support.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';
import '../../widgets/version_label.dart';
import '../staff/staff_gate_screen.dart';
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
    final AppState state = AppScope.of(context);
    if (state.settings['maintenance'] == true) {
      return Scaffold(
        backgroundColor: const Color(0xFFDFF3EF),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.construction_rounded, size: 54, color: AppColors.goldDark),
                const SizedBox(height: 16),
                Text('الخدمة متوقفة مؤقتًا',
                    style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(
                  'بنعمل صيانة سريعة وهنرجع قريب. مش هينفع تبعت طلب دلوقتي.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Text(
                  kSupportContact.isEmpty
                      ? 'لو محتاج حاجة كلّم المشرف'
                      : 'لو محتاج حاجة كلّم المشرف على $kSupportContact',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                ),
                const SizedBox(height: 20),
                SecondaryButton(
                  label: 'حدّث الصفحة',
                  icon: Icons.refresh_rounded,
                  onPressed: () => state.loadSettings(),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) => const StaffGateScreen(adminOnly: true),
                    ),
                  ),
                  child: const Text(
                    'دخول المشرف',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const VersionLabel(small: true),
              ],
            ),
          ),
        ),
      );
    }
    final List<Widget> pages = <Widget>[
      ClientHomeScreen(onOpenOrders: () => _goTo(1)),
      const ClientOrdersScreen(),
      const ClientAccountScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFDFF3EF),
      body: MintBackground(
        child: IndexedStack(index: _index, children: pages),
      ),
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
