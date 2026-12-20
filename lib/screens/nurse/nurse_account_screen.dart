import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../role_choice_screen.dart';

/// حساب الممرض وحالة التوثيق.
class NurseAccountScreen extends StatelessWidget {
  const NurseAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final NurseProfile? profile = state.nurseProfile;
    final bool approved = profile?.verification == VerificationStatus.approved;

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
                    initials(profile?.name ?? ''),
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
                        profile?.name ?? '—',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile?.specialty ?? ''} · ${profile?.years ?? 0} سنين خبرة',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StarRow(rating: profile?.rating ?? 0),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            color: approved ? AppColors.greenSoft : AppColors.amberSoft,
            borderColor: approved ? const Color(0x331E8A5B) : const Color(0x33B07B1E),
            child: Row(
              children: <Widget>[
                Icon(
                  approved ? Icons.verified_rounded : Icons.hourglass_bottom_rounded,
                  color: approved ? AppColors.green : AppColors.amber,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        verificationLabel(profile?.verification ?? VerificationStatus.pending),
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: approved ? AppColors.green : AppColors.amber,
                        ),
                      ),
                      Text(
                        approved
                            ? 'حسابك موثّق وبيظهر للعملاء.'
                            : 'فريق التوثيق بيراجع بطاقتك وترخيصك.',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                InfoRow(
                  label: 'المحافظة',
                  value: profile?.governorate ?? '—',
                  icon: Icons.place_outlined,
                ),
                const Divider(height: 1),
                InfoRow(
                  label: 'الموبايل',
                  value: profile?.phone ?? '—',
                  icon: Icons.phone_outlined,
                ),
                const Divider(height: 1),
                InfoRow(
                  label: 'الزيارات',
                  value: '${profile?.totalVisits ?? 0}',
                  icon: Icons.event_available_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.red, size: 20),
              title: const Text(
                'تسجيل خروج',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.red,
                ),
              ),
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
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'نصيب الممرض ٨٥٪ من قيمة الزيارة.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
