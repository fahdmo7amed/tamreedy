import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../role_choice_screen.dart';

/// حساب العميل.
class ClientAccountScreen extends StatelessWidget {
  const ClientAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppUser? user = state.user;
    final int total = state.clientRequests.length;
    final int done = state.clientRequests
        .where((ServiceRequest r) => r.status == RequestStatus.completed)
        .length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          Text('حسابي', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text(
                    initials(user?.name ?? ''),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user?.name ?? '—',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+20 ${user?.phone ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(child: _StatCard(label: 'كل الطلبات', value: '$total')),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(label: 'زيارات خلصت', value: '$done')),
            ],
          ),
          const SizedBox(height: 18),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _MenuRow(
                  icon: Icons.support_agent_rounded,
                  title: 'تواصل مع الدعم',
                  onTap: () => _showInfo(context, 'الدعم', 'فريق تمريضي متاح ٢٤ ساعة. رقم الدعم هيتضاف قبل النشر.'),
                ),
                const Divider(height: 1),
                _MenuRow(
                  icon: Icons.info_outline_rounded,
                  title: 'عن التطبيق',
                  onTap: () => _showInfo(
                    context,
                    'عن تمريضي',
                    'تمريضي تطبيق رعاية تمريضية منزلية. النسخة دي محلية للتجربة: البيانات على الجهاز، ومفيش دفع حقيقي.',
                  ),
                ),
                const Divider(height: 1),
                _MenuRow(
                  icon: Icons.logout_rounded,
                  title: 'تسجيل خروج',
                  danger: true,
                  onTap: () async {
                    await state.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) => const RoleChoiceScreen(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text('الإصدار 1.0.0', style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  void _showInfo(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: const TextStyle(fontFamily: 'Cairo', fontSize: 17)),
        content: Text(message, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, height: 1.7)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('تمام', style: TextStyle(fontFamily: 'Cairo', color: AppColors.navy)),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? AppColors.red : AppColors.navy;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 13, color: AppColors.muted),
    );
  }
}
