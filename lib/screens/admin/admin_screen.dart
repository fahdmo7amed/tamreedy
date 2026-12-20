import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../role_choice_screen.dart';

/// لوحة الإدارة: الطلبات، الممرضين، والتوثيق.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String _filter = 'الكل';

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<ServiceRequest> requests = _allRequests(state);
    final List<NurseProfile> nurses = state.nurses;
    final List<NurseProfile> pendingVerification = nurses
        .where((NurseProfile n) => n.verification == VerificationStatus.pending)
        .toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          title: const Text('لوحة التحكم'),
          bottom: const TabBar(
            indicatorColor: AppColors.gold,
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.goldSoft,
            labelStyle: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle: TextStyle(fontFamily: 'Cairo', fontSize: 13),
            tabs: <Widget>[
              Tab(text: 'الطلبات'),
              Tab(text: 'الممرضين'),
              Tab(text: 'التوثيق'),
            ],
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'خروج',
              onPressed: () async {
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
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: TabBarView(
          children: <Widget>[
            _RequestsTab(
              requests: requests,
              filter: _filter,
              onFilter: (String value) => setState(() => _filter = value),
            ),
            _NursesTab(nurses: nurses),
            _VerificationTab(
              pending: pendingVerification,
              onDecide: (NurseProfile nurse, VerificationStatus status) =>
                  state.setVerification(nurse.id, status),
            ),
          ],
        ),
      ),
    );
  }

  List<ServiceRequest> _allRequests(AppState state) {
    // الإدارة بتشوف كل الطلبات: طلبات العميل الحالي + الطلبات المفتوحة + الطلبات المكتملة.
    final Map<String, ServiceRequest> unique = <String, ServiceRequest>{};
    for (final ServiceRequest request in <ServiceRequest>[
      ...state.clientRequests,
      ...state.pendingRequests,
      ...state.nurseActiveRequests,
    ]) {
      unique[request.id] = request;
    }
    final List<ServiceRequest> list = unique.values.toList();
    list.sort((ServiceRequest a, ServiceRequest b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }
}

class _RequestsTab extends StatelessWidget {
  const _RequestsTab({
    required this.requests,
    required this.filter,
    required this.onFilter,
  });

  final List<ServiceRequest> requests;
  final String filter;
  final ValueChanged<String> onFilter;

  static const List<String> _filters = <String>[
    'الكل',
    'مستني ممرض',
    'جارية',
    'خلصت',
    'كاش',
    'محفظة',
    'إنستا باي',
    'فيزا',
  ];

  List<ServiceRequest> get _visible {
    switch (filter) {
      case 'مستني ممرض':
        return requests.where((ServiceRequest r) => r.status == RequestStatus.pending).toList();
      case 'جارية':
        return requests
            .where((ServiceRequest r) =>
                r.status == RequestStatus.accepted ||
                r.status == RequestStatus.onTheWay ||
                r.status == RequestStatus.arrived)
            .toList();
      case 'خلصت':
        return requests.where((ServiceRequest r) => r.status == RequestStatus.completed).toList();
      case 'كاش':
        return requests.where((ServiceRequest r) => r.paymentMethod == 'cash').toList();
      case 'محفظة':
        return requests.where((ServiceRequest r) => r.paymentMethod == 'wallet').toList();
      case 'إنستا باي':
        return requests.where((ServiceRequest r) => r.paymentMethod == 'instapay').toList();
      case 'فيزا':
        return requests.where((ServiceRequest r) => r.paymentMethod == 'visa').toList();
      default:
        return requests;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int pending = requests.where((ServiceRequest r) => r.status == RequestStatus.pending).length;
    final int running = requests
        .where((ServiceRequest r) =>
            r.status == RequestStatus.accepted ||
            r.status == RequestStatus.onTheWay ||
            r.status == RequestStatus.arrived)
        .length;
    final int done = requests.where((ServiceRequest r) => r.status == RequestStatus.completed).length;
    final int revenue = requests
        .where((ServiceRequest r) => r.status == RequestStatus.completed)
        .fold<int>(0, (int sum, ServiceRequest r) => sum + r.price);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      physics: const BouncingScrollPhysics(),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _Kpi(label: 'مستنية ممرض', value: '$pending')),
            const SizedBox(width: 10),
            Expanded(child: _Kpi(label: 'جارية', value: '$running')),
            const SizedBox(width: 10),
            Expanded(child: _Kpi(label: 'خلصت', value: '$done')),
          ],
        ),
        const SizedBox(height: 10),
        AppCard(
          color: AppColors.navy,
          borderColor: AppColors.navy,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              const Icon(Icons.payments_outlined, color: AppColors.gold, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'قيمة الزيارات المكتملة',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13, color: AppColors.goldSoft),
                ),
              ),
              Text(
                money(revenue),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8),
            itemBuilder: (BuildContext context, int index) {
              final String label = _filters[index];
              final bool selected = label == filter;
              return GestureDetector(
                onTap: () => onFilter(label),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.navy : AppColors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: selected ? AppColors.navy : AppColors.line),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.white : AppColors.ink,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (_visible.isEmpty)
          const EmptyState(
            icon: Icons.inbox_outlined,
            title: 'مفيش طلبات',
            message: 'مفيش طلبات مطابقة للفلتر ده.',
          )
        else
          ..._visible.map((ServiceRequest request) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${request.clientName} · ${request.serviceName} · ${request.paymentMethodLabel}'
                              '${request.itemsTotal > 0 ? ' · الإجمالي ${money(request.grandTotal)} (خدمة + مستلزمات)' : ''}',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          StatusChip(status: request.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.place_outlined, size: 14, color: AppColors.muted),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${request.governorate} · ${relativeDayLabel(request.day)} ${request.slot}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            money(request.price),
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ],
                      ),
                      if (request.nurseName != null) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          'الممرض: ${request.nurseName}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}

class _NursesTab extends StatelessWidget {
  const _NursesTab({required this.nurses});

  final List<NurseProfile> nurses;

  @override
  Widget build(BuildContext context) {
    final int available = nurses.where((NurseProfile n) => n.available).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      physics: const BouncingScrollPhysics(),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _Kpi(label: 'كل الممرضين', value: '${nurses.length}')),
            const SizedBox(width: 10),
            Expanded(child: _Kpi(label: 'متاحين دلوقتي', value: '$available')),
          ],
        ),
        const SizedBox(height: 16),
        if (nurses.isEmpty)
          const EmptyState(
            icon: Icons.groups_outlined,
            title: 'مفيش ممرضين',
            message: 'أول ما ممرض يسجل هتلاقيه هنا.',
          )
        else
          ...nurses.map((NurseProfile nurse) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Text(
                          initials(nurse.name),
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              nurse.name,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            Text(
                              '${nurse.specialty} · ${nurse.governorate} · ${nurse.totalVisits} زيارة',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          StarRow(rating: nurse.rating),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: nurse.available ? AppColors.greenSoft : AppColors.cream,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              nurse.available ? 'متاح' : 'مش متاح',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: nurse.available ? AppColors.green : AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}

class _VerificationTab extends StatelessWidget {
  const _VerificationTab({required this.pending, required this.onDecide});

  final List<NurseProfile> pending;
  final void Function(NurseProfile nurse, VerificationStatus status) onDecide;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      physics: const BouncingScrollPhysics(),
      children: <Widget>[
        AppCard(
          color: AppColors.goldSoft,
          borderColor: const Color(0x33C8933A),
          child: Row(
            children: <Widget>[
              const Icon(Icons.fact_check_outlined, color: AppColors.goldDark, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${pending.length} حساب مستني مراجعة',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.goldDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (pending.isEmpty)
          const EmptyState(
            icon: Icons.verified_outlined,
            title: 'مفيش حسابات مستنية',
            message: 'كل الممرضين اتراجعوا.',
          )
        else
          ...pending.map((NurseProfile nurse) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration:
                                const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Text(
                              initials(nurse.name),
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  nurse.name,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '${nurse.specialty} · ${nurse.governorate} · ${nurse.years} سنين خبرة',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => onDecide(nurse, VerificationStatus.rejected),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.red,
                                side: const BorderSide(color: AppColors.red),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              child: const Text('رفض'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => onDecide(nurse, VerificationStatus.approved),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.navy,
                                foregroundColor: AppColors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              child: const Text('قبول'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 20,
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
