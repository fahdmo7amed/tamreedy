import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

/// «التحكم»: كل مفتاح في التطبيق يتفتح ويتقفل من هنا، من غير بناء جديد.
class AdminControlScreen extends StatefulWidget {
  const AdminControlScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminControlScreen> createState() => _AdminControlScreenState();
}

class _AdminControlScreenState extends State<AdminControlScreen> {
  final TextEditingController _search = TextEditingController();
  Map<String, bool> _settings = <String, bool>{};
  List<Map<String, dynamic>> _services = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _products = const <Map<String, dynamic>>[];
  bool _loading = true;

  static const List<List<String>> _switches = <List<String>>[
    <String>['section_nursing', 'قسم: تمريض عام'],
    <String>['section_lab', 'قسم: تحاليل منزلية'],
    <String>['section_elderly', 'قسم: رعاية كبار السن'],
    <String>['section_products', 'قسم: الأدوية والأدوات'],
    <String>['feature_rating', 'التقييم بعد الزيارة'],
    <String>['feature_gender', 'تفضيل ممرض / ممرضة'],
    <String>['feature_payments', 'طرق الدفع (المفتاح الرئيسي)'],
    <String>['pay_cash', 'الدفع: كاش'],
    <String>['pay_wallet', 'الدفع: محفظة موبايل'],
    <String>['pay_instapay', 'الدفع: إنستا باي'],
    <String>['pay_visa', 'الدفع: فيزا'],
    <String>['feature_map', 'الخريطة والدبوس'],
    <String>['feature_supplies', 'المستلزمات مع الطلب'],
    <String>['feature_nurse_signup', 'تسجيل ممرضين جدد'],
    <String>['maintenance', 'إيقاف الخدمة مؤقتًا (صيانة)'],
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.adminSettings();
    final List<Map<String, dynamic>> services = await remote.services();
    final List<Map<String, dynamic>> products = await remote.products();
    if (!mounted) {
      return;
    }
    setState(() {
      _settings = <String, bool>{
        for (final Map<String, dynamic> r in rows)
          (r['key'] ?? '').toString(): r['value'] == true || r['value'] == 'true',
      };
      _services = services;
      _products = products;
      _loading = false;
    });
  }

  Future<void> _toggle(String key, bool value) async {
    if (key == 'maintenance' && value) {
      final bool? ok = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          title: const Text('تقفل الخدمة على المرضى والممرضين؟'),
          content: const Text(
            'طول ما المفتاح ده مفتوح، المرضى مش هيقدروا يبعتوا طلبات والممرضين مش هيقدروا يستلموا. '
            'إنت كمشرف بتفضل داخل عادي وتقدر تقفله من هنا أو من لوحة الويب في أي وقت.',
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('لا')),
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('أيوه، اقفلها')),
          ],
        ),
      );
      if (ok != true) {
        return;
      }
    }
    final RemoteRequests remote = AppScope.read(context).remote;
    setState(() => _settings = <String, bool>{..._settings, key: value});
    final bool ok = await remote.adminSetSetting(key, value);
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() => _settings = <String, bool>{..._settings, key: !value});
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('مش قادرين نحفظ. جرب تاني.')));
      return;
    }
    await AppScope.read(context).loadSettings();
  }

  Future<void> _toggleService(Map<String, dynamic> s, bool active) async {
    final RemoteRequests remote = AppScope.read(context).remote;
    await remote.adminUpsertService(
      id: s['id']?.toString(),
      name: (s['name'] ?? '').toString(),
      price: ((s['price'] as num?) ?? 0).toDouble(),
      shareType: (s['nurse_share_type'] ?? 'percent').toString(),
      shareValue: ((s['nurse_share_value'] as num?) ?? 0).toDouble(),
      active: active,
      kind: (s['kind'] ?? 'nursing').toString(),
      section: (s['section'] ?? 'nursing_general').toString(),
    );
    await _load();
  }

  Future<void> _toggleProduct(Map<String, dynamic> p, bool active) async {
    final RemoteRequests remote = AppScope.read(context).remote;
    await remote.adminUpsertProduct(
      id: p['id']?.toString(),
      name: (p['name'] ?? '').toString(),
      category: (p['category'] ?? 'مستلزمات').toString(),
      price: ((p['price'] as num?) ?? 0).toDouble(),
      active: active,
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _search.text.trim();
    final List<Map<String, dynamic>> services = _services
        .where((Map<String, dynamic> s) => q.isEmpty || (s['name'] ?? '').toString().contains(q))
        .toList(growable: false);
    final List<Map<String, dynamic>> products = _products
        .where((Map<String, dynamic> p) => q.isEmpty || (p['name'] ?? '').toString().contains(q))
        .toList(growable: false);

    final Widget body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        if (!widget.embedded) ...<Widget>[
          Text('التحكم', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'أي مفتاح هنا بيتطبق على التطبيق من غير تحديث.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
        ],
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          )
        else ...<Widget>[
          AppCard(
            child: Column(
              children: <Widget>[
                for (final List<String> sw in _switches)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _settings[sw[0]] ?? true,
                    title: Text(
                      sw[1],
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: sw[0] == 'maintenance' ? FontWeight.w700 : FontWeight.w600,
                        color: sw[0] == 'maintenance' ? AppColors.red : AppColors.navy,
                      ),
                    ),
                    onChanged: (bool value) => _toggle(sw[0], value),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: (String value) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'دوّر على خدمة أو بند عشان تقفله',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 10),
          ...services.map((Map<String, dynamic> s) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: (s['active'] as bool?) ?? true,
                title: Text(
                  (s['name'] ?? '').toString(),
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.navy),
                ),
                subtitle: Text(
                  '${(s['section'] ?? 'nursing_general') == 'lab' ? 'تحليل' : (s['section'] == 'elderly' ? 'كبار السن' : 'تمريض')} · ${s['price']} ج',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onChanged: (bool value) => _toggleService(s, value),
              )),
          ...products.map((Map<String, dynamic> p) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: (p['active'] as bool?) ?? true,
                title: Text(
                  (p['name'] ?? '').toString(),
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.navy),
                ),
                subtitle: Text(
                  '${p['category']} · ${p['price']} ج',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onChanged: (bool value) => _toggleProduct(p, value),
              )),
        ],
      ],
    );

    if (widget.embedded) {
      return body;
    }
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('التحكم')),
      body: SafeArea(child: body),
    );
  }
}
