import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

/// شاشة الممرض اللي لسه مستني موافقة المشرف.
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key, required this.profile, required this.onSignOut});

  final StaffProfile? profile;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    final bool rejected = profile?.isRejected ?? false;
    final bool suspended = profile?.isSuspended ?? false;
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: <Widget>[
              const Spacer(),
              Icon(
                suspended
                    ? Icons.pause_circle_filled_rounded
                    : rejected
                        ? Icons.block_rounded
                        : Icons.hourglass_top_rounded,
                size: 64,
                color: suspended || rejected ? AppColors.red : AppColors.gold,
              ),
              const SizedBox(height: 16),
              Text(
                suspended
                    ? 'حسابك موقوف'
                    : rejected
                        ? 'حسابك مرفوض'
                        : 'طلبك مستني موافقة المشرف',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                suspended
                    ? 'حسابك موقوف — كلّم المشرف.'
                    : rejected
                        ? 'كلم المشرف لو في حاجة غلط في بياناتك.'
                        : 'المشرف هيراجع بياناتك ويوافق على حسابك. أول ما يتوافق هتقدر تشوف الطلبات في محافظتك.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (suspended) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  'بياناتك وتقييماتك وسجل شغلك زي ما هي. أول ما المشرف يرجّع حسابك هترجعي تشوفي الطلبات عادي.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (profile != null) ...<Widget>[
                const SizedBox(height: 18),
                AppCard(
                  child: Column(
                    children: <Widget>[
                      InfoRow(label: 'الاسم', value: profile!.fullName),
                      InfoRow(label: 'المحافظة', value: profile!.governorate),
                      InfoRow(
                        label: 'الحالة',
                        value: suspended
                            ? 'موقوف'
                            : rejected
                                ? 'مرفوض'
                                : 'مستني موافقة',
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              SecondaryButton(label: 'خروج', onPressed: () => onSignOut()),
            ],
          ),
        ),
      ),
    );
  }
}
