import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// «الحسابات» عند المشرف: التحصيل من المريض والدفع للممرض + أسعار الخدمات.
class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({super.key});

  @override
  State<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends State<AdminAccountsScreen> {
  Map<String, dynamic>? _data;
  List<Map<String, dynamic>> _services = const <Map<String, dynamic>>[];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) {
      return;
    }
    final RemoteRequests remote = AppScope.read(context).remote;
    try {
      final Map<String, dynamic>? data = await remote.adminAccounts();
      final List<Map<String, dynamic>> services = await remote.services();
      if (!mounted) {
        return;
      }
      setState(() {
        _data = data;
        _services = services;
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

  double _money(String key) => ((_data?[key] as num?) ?? 0).toDouble();

  Future<void> _toggle(Map<String, dynamic> row, bool collected) async {
    final RemoteRequests remote = AppScope.read(context).remote;
    final bool current = collected
        ? row['collected_at'] != null
        : row['paid_nurse_at'] != null;
    try {
      if (collected) {
        await remote.markCollected((row['id'] ?? '').toString(), !current);
      } else {
        await remote.markPaid((row['id'] ?? '').toString(), !current);
      }
      await _load();
    } on BackendUnavailable catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _editService(Map<String, dynamic>? service) async {
    final TextEditingController name = TextEditingController(text: (service?['name'] ?? '').toString());
    final TextEditingController price =
        TextEditingController(text: (service?['price'] ?? 0).toString());
    final TextEditingController share =
        TextEditingController(text: (service?['nurse_share_value'] ?? 0).toString());
    String type = (service?['nurse_share_type'] ?? 'percent').toString();
    String kind = (service?['kind'] ?? 'nursing').toString();
    String section = (service?['section'] ?? (kind == 'lab' ? 'lab' : 'nursing_general')).toString();
    bool active = (service?['active'] as bool?) ?? true;
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(service == null ? 'خدمة جديدة' : 'تعديل الخدمة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الخدمة')),
              DropdownButtonFormField<String>(
                value: section,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'القسم'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: 'nursing_general', child: Text('تمريض عام')),
                  DropdownMenuItem<String>(value: 'lab', child: Text('تحاليل منزلية')),
                  DropdownMenuItem<String>(value: 'elderly', child: Text('رعاية كبار السن')),
                ],
                onChanged: (String? value) {
                  section = value ?? section;
                  kind = section == 'lab' ? 'lab' : 'nursing';
                },
              ),
              TextField(
                controller: price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'السعر (جنيه)'),
              ),
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'نصيب الممرض'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: 'percent', child: Text('نسبة %')),
                  DropdownMenuItem<String>(value: 'fixed', child: Text('مبلغ ثابت')),
                ],
                onChanged: (String? value) => type = value ?? type,
              ),
              TextField(
                controller: share,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: type == 'percent' ? 'النسبة %' : 'المبلغ بالجنيه',
                ),
              ),
              SwitchListTile(
                value: active,
                contentPadding: EdgeInsets.zero,
                title: const Text('متاحة للحجز'),
                onChanged: (bool value) => active = value,
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('حفظ')),
        ],
      ),
    );
    if (saved != true) {
      return;
    }
    if (name.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('اسم الخدمة مطلوب.')));
      return;
    }
    try {
      await remote.adminUpsertService(
        id: service?['id']?.toString(),
        name: name.text.trim(),
        price: double.tryParse(price.text.trim()) ?? 0,
        shareType: type,
        shareValue: double.tryParse(share.text.trim()) ?? 0,
        active: active,
        kind: kind,
        section: section,
      );
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  /// صفوف خدمات قسم واحد (تمريض أو تحاليل) بترويسة.
  List<Widget> _serviceRows(String kind, String title) {
    final List<Map<String, dynamic>> rows = _services
        .where((Map<String, dynamic> s) =>
            (s['section'] ?? (s['kind'] == 'lab' ? 'lab' : 'nursing_general')).toString() == kind)
        .toList(growable: false);
    if (rows.isEmpty) {
      return const <Widget>[];
    }
    return <Widget>[
      const SizedBox(height: 10),
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 6),
      ...rows.map((Map<String, dynamic> s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text((s['name'] ?? '').toString(),
                            style: Theme.of(context).textTheme.titleSmall),
                        Text(
                          '${(s['price'] ?? 0)} جنيه · ${s['nurse_share_type'] == 'fixed' ? '${s['nurse_share_value']} جنيه للممرض' : '${s['nurse_share_value']}% للممرض'}${(s['active'] as bool? ?? true) ? '' : ' · متوقفة'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _editService(s),
                    child: const Text('تعديل'),
                  ),
                ],
              ),
            ),
          )),
    ];
  }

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
                Text('مش قادرين نجيب الحسابات', style: Theme.of(context).textTheme.titleMedium),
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

    final List<dynamic> rows = (_data?['rows'] as List<dynamic>?) ?? <dynamic>[];
    final List<Map<String, dynamic>> visits = rows
        .map((dynamic r) => Map<String, dynamic>.from(r as Map))
        .where((Map<String, dynamic> r) {
      switch (_filter) {
        case 'uncollected':
          return r['collected_at'] == null;
        case 'unpaid':
          return r['paid_nurse_at'] == null;
        case 'collected':
          return r['collected_at'] != null;
        case 'paid':
          return r['paid_nurse_at'] != null;
        default:
          return true;
      }
    }).toList();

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
              _Money(label: 'النهارده', value: _money('today')),
              _Money(label: 'الشهر', value: _money('month')),
              _Money(label: 'الإجمالي', value: _money('all_time')),
              _Money(label: 'مستحق للممرضين', value: _money('owed_to_nurses')),
              _Money(label: 'لسه ما اتحصلش', value: _money('uncollected')),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'السعر للخدمة فقط — الأدوية والمستلزمات على المريض.',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.muted, height: 1.6),
          ),
          const SizedBox(height: 12),
          SectionTitle(title: 'أسعار الخدمات'),
          ..._serviceRows('nursing_general', 'تمريض عام'),
          ..._serviceRows('elderly', 'رعاية كبار السن'),
          ..._serviceRows('lab', 'تحاليل منزلية'),
          TextButton.icon(
            onPressed: () => _editService(<String, dynamic>{'kind': 'nursing'}),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('أضف خدمة تمريض'),
          ),
          TextButton.icon(
            onPressed: () => _editService(<String, dynamic>{'kind': 'lab'}),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('أضف تحليل'),
          ),
          const SizedBox(height: 12),
          SectionTitle(title: 'الزيارات المكتملة'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final List<String> opt in <List<String>>[
                  <String>['all', 'الكل'],
                  <String>['uncollected', 'ما اتحصلش'],
                  <String>['collected', 'اتحصل'],
                  <String>['unpaid', 'ما اتدفعش'],
                  <String>['paid', 'اتدفع'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(opt[1]),
                      selected: _filter == opt[0],
                      onSelected: (_) => setState(() => _filter = opt[0]),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (visits.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'مفيش زيارات مكتملة',
              message: 'أول ما زيارة تخلص هتظهر هنا بالحساب.',
            )
          else
            ...visits.map((Map<String, dynamic> r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                (r['patient_name'] ?? 'مريض').toString(),
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${money(((r['service_price'] as num?) ?? 0).toDouble())}',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w700,
                                color: AppColors.goldDark,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${r['service_type'] ?? ''} · ${r['governorate'] ?? ''}${(r['markaz'] ?? '') == '' ? '' : ' · ${r['markaz']}'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          'نصيب الممرض: ${money(((r['nurse_share_amount'] as num?) ?? 0).toDouble())} · نصيب المنصة: ${money(((r['platform_share_amount'] as num?) ?? 0).toDouble())} · الدفع: ${switch (r['payment_method']) {
                            'wallet' => 'محفظة',
                            'instapay' => 'إنستا باي',
                            'visa' => 'فيزا',
                            _ => 'كاش',
                          }}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          'الممرض: ${(r['nurse_name'] ?? '—')}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: SecondaryButton(
                                label: r['collected_at'] == null
                                    ? 'اتحصّل من المريض'
                                    : 'اتحصّل ✓ (الغِ)',
                                onPressed: () => _toggle(r, true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SecondaryButton(
                                label: r['paid_nurse_at'] == null
                                    ? 'اتدفع للممرض'
                                    : 'اتدفع ✓ (الغِ)',
                                onPressed: () => _toggle(r, false),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

class _Money extends StatelessWidget {
  const _Money({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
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
            money(value),
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.muted)),
        ],
      ),
    );
  }
}
