import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/preview.dart';
import '../client/client_home_screen.dart';
import '../nurse/requests_board_screen.dart';

/// معاينة المشرف: شاشة المريض وشاشة الممرض زي ما بيشوفوها، من غير أي كتابة.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  int _index = 0;

  static void _noop() {}

  @override
  void initState() {
    super.initState();
    PreviewMode.active = true;
  }

  @override
  void dispose() {
    PreviewMode.active = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              color: AppColors.gold,
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.visibility_outlined, size: 18, color: AppColors.navy),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'معاينة — مفيش أي طلب بيتحجز أو بيتحفظ',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'رجوع للأدمن',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: const <Widget>[
                  ClientHomeScreen(onOpenOrders: _noop),
                  RequestsBoardScreen(embedded: true),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int index) => setState(() => _index = index),
        height: 62,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.navy),
            label: 'شاشة المريض',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services_rounded, color: AppColors.navy),
            label: 'شاشة الممرض',
          ),
        ],
      ),
    );
  }
}
