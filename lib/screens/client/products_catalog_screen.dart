import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'service_pick_screen.dart';
import '../../widgets/mint_background.dart';

/// كتالوج الأدوية والأدوات: بيتصفح بس، والطلب بيبدأ من هنا ببند مختار.
class ProductsCatalogScreen extends StatefulWidget {
  const ProductsCatalogScreen({super.key});

  @override
  State<ProductsCatalogScreen> createState() => _ProductsCatalogScreenState();
}

class _ProductsCatalogScreenState extends State<ProductsCatalogScreen> {
  final TextEditingController _search = TextEditingController();
  List<Map<String, dynamic>> _products = const <Map<String, dynamic>>[];
  bool _loading = true;
  bool _failed = false;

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
    setState(() {
      _loading = true;
      _failed = false;
    });
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.products();
    if (!mounted) {
      return;
    }
    setState(() {
      _products = rows;
      _loading = false;
      _failed = rows.isEmpty;
    });
  }

  List<Map<String, dynamic>> get _visible {
    final String q = _search.text.trim();
    if (q.isEmpty) {
      return _products;
    }
    return _products
        .where((Map<String, dynamic> p) =>
            (p['name'] ?? '').toString().contains(q) ||
            (p['category'] ?? '').toString().contains(q))
        .toList(growable: false);
  }

  void _order(Map<String, dynamic> product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ServicePickScreen(
          initialProduct: <String, dynamic>{
            'product_id': product['id'],
            'name': product['name'],
            'unit_price': product['price'],
            'quantity': 1,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
      appBar: AppBar(title: const Text('الأدوية والأدوات')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: (String value) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'دوّر — شاش، سرنجة، محلول…',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              physics: const BouncingScrollPhysics(),
              children: <Widget>[
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                  )
                else if (_failed)
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        const Icon(Icons.wifi_off_rounded, color: AppColors.goldDark),
                        const SizedBox(height: 8),
                        const Text(
                          'مش قادرين نجيب الأدوية والأدوات دلوقتي.',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 13, color: AppColors.navy),
                        ),
                        const SizedBox(height: 8),
                        SecondaryButton(
                            label: 'جرب تاني', icon: Icons.refresh_rounded, onPressed: _load),
                      ],
                    ),
                  )
                else if (_visible.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'مفيش نتايج',
                    message: 'جرب كلمة تانية.',
                  )
                else
                  ..._visible.map((Map<String, dynamic> p) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          onTap: () => _order(p),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.goldSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(Icons.medication_outlined,
                                    color: AppColors.goldDark, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      (p['name'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    Text(
                                      (p['category'] ?? '').toString(),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                money(((p['price'] as num?) ?? 0).toDouble()),
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.goldDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
                const SizedBox(height: 8),
                const Text(
                  'الطلب بيتم مع زيارة: اختار الخدمة أو التحليل اللي معاه.',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.muted, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
