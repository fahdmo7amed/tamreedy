import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// أرباح الممرض.
class NurseEarningsScreen extends StatelessWidget {
  const NurseEarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final NurseProfile? profile = state.nurseProfile;
    final List<Visit> visits = state.nurseVisits;
    final int weekEarnings = visits
        .where((Visit v) => DateTime.now().difference(v.startedAt).inDays < 7)
        .fold<int>(0, (int sum, Visit v) => sum + v.earnings);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          Text('الأرباح', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: <Color>[AppColors.navy, AppColors.navySoft],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'الرصيد المتاح',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.goldSoft),
                ),
                const SizedBox(height: 4),
                Text(
                  money(profile?.balance ?? 0),
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    const Icon(Icons.trending_up_rounded, size: 16, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Text(
                      'آخر ٧ أيام: ${money(weekEarnings)}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.goldSoft,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${profile?.totalVisits ?? 0} زيارة',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.goldSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () => _requestTransfer(context, profile?.balance ?? 0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.navyDeep,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('اطلب تحويل'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle(title: 'الحركة'),
          if (visits.isEmpty)
            const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'مفيش حركة لسه',
              message: 'أول زيارة تخلصها هتلاقي قيمتها هنا.',
            )
          else
            ...visits.map((Visit visit) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: visit.completedAt == null ? AppColors.amberSoft : AppColors.greenSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            visit.completedAt == null
                                ? Icons.timer_outlined
                                : Icons.check_rounded,
                            size: 18,
                            color: visit.completedAt == null ? AppColors.amber : AppColors.green,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                visit.serviceName,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                              ),
                              Text(
                                '${relativeDayLabel(dayIso(visit.startedAt))} · ${clockLabel(visit.startedAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '+${money(visit.earnings)}',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: visit.completedAt == null ? AppColors.muted : AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  void _requestTransfer(BuildContext context, int balance) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('طلب تحويل', style: TextStyle(fontFamily: 'Cairo', fontSize: 17)),
        content: Text(
          balance <= 0
              ? 'مفيش رصيد متاح للتحويل دلوقتي.'
              : 'طلب التحويل بيتنفذ على فودافون كاش أو إنستاباي خلال ٢٤ ساعة. في النسخة التجريبية الطلب مش بيتبعت فعلًا.',
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, height: 1.7),
        ),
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
