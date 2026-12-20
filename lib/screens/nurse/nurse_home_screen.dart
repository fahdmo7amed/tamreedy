import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'nurse_request_screen.dart';

/// رئيسية الممرض: الاستجابة، الطلبات الجديدة، والزيارة الحالية.
class NurseHomeScreen extends StatefulWidget {
  const NurseHomeScreen({super.key, required this.onOpenEarnings});

  final VoidCallback onOpenEarnings;

  @override
  State<NurseHomeScreen> createState() => _NurseHomeScreenState();
}

class _NurseHomeScreenState extends State<NurseHomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // تحديث دوري: طلبات العملاء الجديدة تظهر من غير ما تعمل refresh.
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        AppScope.read(context).refresh();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final NurseProfile? profile = state.nurseProfile;
    final bool available = profile?.available ?? false;
    final bool approved = profile?.verification == VerificationStatus.approved;

    final List<ServiceRequest> incoming = available
        ? state.pendingRequests
            .where((ServiceRequest r) =>
                profile == null || profile.governorate.isEmpty || r.governorate == profile.governorate)
            .toList()
        : <ServiceRequest>[];

    final List<Visit> todayVisits = state.nurseVisits
        .where((Visit v) =>
            v.startedAt.year == DateTime.now().year &&
            v.startedAt.month == DateTime.now().month &&
            v.startedAt.day == DateTime.now().day)
        .toList();
    final int todayEarnings =
        todayVisits.fold<int>(0, (int sum, Visit v) => sum + v.earnings);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'أهلاً ${profile?.name.split(' ').first ?? ''}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        '${profile?.specialty ?? ''} · ${profile?.governorate ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (profile != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: approved ? AppColors.greenSoft : AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      verificationLabel(profile.verification),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: approved ? AppColors.green : AppColors.amber,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              color: available ? AppColors.navy : AppColors.white,
              child: Row(
                children: <Widget>[
                  Icon(
                    available ? Icons.bolt_rounded : Icons.bedtime_outlined,
                    color: available ? AppColors.gold : AppColors.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          available ? 'متاح للعمل' : 'مش متاح دلوقتي',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: available ? AppColors.white : AppColors.navy,
                          ),
                        ),
                        Text(
                          available
                              ? 'بتوصلك طلبات في ${profile?.governorate ?? 'محافظتك'}'
                              : 'شغّل الاستجابة عشان توصلك طلبات',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            color: available ? AppColors.goldSoft : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: available,
                    onChanged: profile == null ? null : state.setAvailability,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    label: 'زيارات النهاردة',
                    value: '${todayVisits.length}',
                    icon: Icons.event_available_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'تقييمك',
                    value: ratingText(profile?.rating ?? 0),
                    icon: Icons.star_border_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'أرباح النهاردة',
                    value: moneyShort(todayEarnings),
                    icon: Icons.payments_outlined,
                  ),
                ),
              ],
            ),
            if (state.nurseActiveRequests.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              const SectionTitle(title: 'زيارة شغالة'),
              ...state.nurseActiveRequests.map((ServiceRequest request) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ActiveCard(
                      request: request,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              NurseRequestScreen(requestId: request.id),
                        ),
                      ),
                    ),
                  )),
            ],
            const SizedBox(height: 20),
            SectionTitle(
              title: 'طلبات جديدة',
              action: available ? 'تحديث' : null,
              onAction: state.refresh,
            ),
            if (!available)
              const EmptyState(
                icon: Icons.power_settings_new_rounded,
                title: 'الاستجابة مقفولة',
                message: 'شغّل «متاح للعمل» عشان توصلك طلبات العملاء في محافظتك.',
              )
            else if (incoming.isEmpty)
              const EmptyState(
                icon: Icons.inbox_outlined,
                title: 'مفيش طلبات دلوقتي',
                message: 'أول ما عميل يطلب زيارة في محافظتك هتلاقيها هنا.',
              )
            else
              ...incoming.map((ServiceRequest request) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RequestCard(
                      request: request,
                      approved: approved,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              NurseRequestScreen(requestId: request.id),
                        ),
                      ),
                    ),
                  )),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'نسخة تجريبية محلية — البيانات على الجهاز ده بس.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 17, color: AppColors.gold),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({required this.request, required this.onTap});

  final ServiceRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: AppColors.gold,
      child: Row(
        children: <Widget>[
          const Icon(Icons.local_hospital_outlined, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${request.clientName} · ${request.serviceName}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${relativeDayLabel(request.day)} · ${request.slot}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StatusChip(status: request.status),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.approved,
    required this.onTap,
  });

  final ServiceRequest request;
  final bool approved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  request.serviceName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                money(request.nurseShare),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(Icons.person_outline_rounded, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(request.clientName, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 12),
              const Icon(Icons.place_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(request.governorate, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(Icons.schedule_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${relativeDayLabel(request.day)} · ${request.slot}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                approved ? 'نصيبك من الزيارة' : 'مستني توثيق',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 10.5,
                  color: approved ? AppColors.muted : AppColors.amber,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
