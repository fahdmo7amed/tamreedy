import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// «لوحة تحكم»: أرقام حقيقية من السيرفر في نداء واحد.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key, this.onOpenNurses});

  final VoidCallback? onOpenNurses;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) {
      return;
    }
    try {
      final Map<String, dynamic>? data = await AppScope.read(context).remote.adminDashboard();
      if (!mounted) {
        return;
      }
      setState(() {
        _data = data;
        _error = data == null ? 'الحساب ده مش حساب مشرف.' : null;
        _loading = false;
      });
    } on BackendUnavailable catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  int _num(String key) => ((_data?[key] as num?) ?? 0).toInt();

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('مش قادرين نجيب الأرقام', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(_error!, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                SecondaryButton(label: 'حاول تاني', onPressed: _load),
              ],
            ),
          ),
        ],
      );
    }

    final List<dynamic> recent = (_data?['recent'] as List<dynamic>?) ?? <dynamic>[];
    final List<dynamic> govs = (_data?['by_governorate'] as List<dynamic>?) ?? <dynamic>[];
    final int maxGov = govs.isEmpty
        ? 1
        : govs
            .map((dynamic g) => ((g as Map<String, dynamic>)['c'] as num?)?.toInt() ?? 0)
            .reduce((int a, int b) => a > b ? a : b);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _Stat(title: 'طلبات النهارده', value: '${_num('today_total')}'),
              _Stat(title: 'مفتوحة', value: '${_num('open_pending')}'),
              _Stat(title: 'شغالة', value: '${_num('accepted')}'),
              _Stat(title: 'مكتملة', value: '${_num('completed')}'),
              _Stat(
                title: 'متوسط التقييم',
                value: _num('ratings_count') == 0
                    ? '—'
                    : '${(_data?['avg_rating'] ?? 0)} من ٥',
              ),
              _Stat(title: 'ممرضين معتمدين', value: '${_num('nurses_approved')}'),
              _Stat(title: 'مستنيين موافقة', value: '${_num('nurses_pending')}'),
            ],
          ),
          const SizedBox(height: 16),
          if (_num('nurses_pending') > 0 && widget.onOpenNurses != null) ...<Widget>[
            AppCard(
              color: AppColors.amberSoft,
              child: Row(
                children: <Widget>[
                  const Icon(Icons.hourglass_empty_rounded, color: AppColors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'مستنيين موافقتك: ${_num('nurses_pending')}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onOpenNurses,
                    child: const Text('افتح الممرضين'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          SectionTitle(title: 'آخر الطلبات'),
          if (recent.isEmpty)
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'مفيش طلبات لسه',
              message: 'أول ما يوصل طلب هيظهر هنا.',
            )
          else
            ...recent.map((dynamic item) {
              final Map<String, dynamic> row = Map<String, dynamic>.from(item as Map);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              (row['patient_name'] ?? 'مريض').toString(),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${row['governorate'] ?? ''} · ${row['markaz'] ?? ''} · ${row['service_type'] ?? ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _statusLabel((row['status'] ?? '').toString()),
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.goldDark,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          SectionTitle(title: 'طلبات النهارده حسب المحافظة'),
          if (govs.isEmpty)
            const Text(
              'مفيش طلبات النهارده لسه.',
              style: TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.muted),
            )
          else
            ...govs.map((dynamic item) {
              final Map<String, dynamic> row = Map<String, dynamic>.from(item as Map);
              final int c = ((row['c'] as num?) ?? 0).toInt();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 90,
                      child: Text(
                        (row['governorate'] ?? '').toString(),
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 12),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: maxGov == 0 ? 0 : c / maxGov,
                          minHeight: 10,
                          backgroundColor: AppColors.cream,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$c',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 10),
          Text(
            'آخر تحديث: ${clockLabel(DateTime.now())}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'accepted':
        return 'اتاخد';
      case 'completed':
      case 'done':
        return 'خلص';
      case 'cancelled':
        return 'ملغي';
      default:
        return 'مستني';
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
