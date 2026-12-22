import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import 'auth/patient_auth_screen.dart';
import 'staff/staff_gate_screen.dart';
import '../../widgets/mint_background.dart';

/// اختيار الدور: عميل / ممرض / الإدارة.
class RoleChoiceScreen extends StatelessWidget {
  const RoleChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: <Widget>[
              const Spacer(),
              const BrandMark(size: 78),
              const SizedBox(height: 10),
              Text(
                'إنت مين؟',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'اختار دورك عشان نوديك على شاشتك',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 26),
              _RoleCard(
                title: 'أنا مريض',
                subtitle: 'محتاج ممرض يجي البيت',
                icon: Icons.person_outline_rounded,
                filled: true,
                onTap: () => _openAuth(context, UserRole.client),
              ),
              const SizedBox(height: 14),
              _RoleCard(
                title: 'أنا ممرض',
                subtitle: AppScope.of(context).on('feature_nurse_signup')
                    ? 'ممرض مرخّص وعايز تستقبل زيارات'
                    : 'التسجيل مقفول مؤقتًا — الدخول للحسابات القديمة شغال',
                icon: Icons.medical_services_outlined,
                filled: false,
                onTap: () => _openStaff(context),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _openStaff(context, admin: true),
                child: const Text(
                  'دخول المشرف',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    color: AppColors.muted,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'الطلبات بتوصل للممرضين المعتمدين في محافظتك.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }

  void _openStaff(BuildContext context, {bool admin = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => StaffGateScreen(adminOnly: admin),
      ),
    );
  }

  void _openAuth(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => role == UserRole.client
            ? const PatientAuthScreen()
            : const PatientAuthScreen(startWithSignUp: true),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = filled ? AppColors.navy : AppColors.white;
    final Color titleColor = filled ? AppColors.white : AppColors.navy;
    final Color subtitleColor = filled ? AppColors.goldSoft : AppColors.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: filled ? AppColors.navy : AppColors.line, width: 1.4),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x140B2A4E), blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: filled ? const Color(0x1FC8933A) : AppColors.goldSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: AppColors.gold, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontFamily: 'Cairo', fontSize: 12, color: subtitleColor),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: subtitleColor),
          ],
        ),
      ),
    );
  }
}
