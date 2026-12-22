import 'package:flutter/material.dart';

import '../../config/support.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/mint_background.dart';
import '../../widgets/common.dart';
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
                  'بنعمل صيانة سريعة وهنرجع قريب. مش هينفع تستلم طلبات دلوقتي.',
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
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFEAF5F2),
      body: MintBackground(
        quiet: true,
        child: IndexedStack(
          index: _index,
          children: const <Widget>[
            RequestsBoardScreen(),
            StaffAccountScreen(),
          ],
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
