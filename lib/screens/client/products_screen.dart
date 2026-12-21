import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'address_screen.dart';
import 'draft.dart';
import '../../widgets/mint_background.dart';

/// خطوة اختيارية: أدوية ومستلزمات مع الزيارة.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.draft});

  final RequestDraft draft;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _search = TextEditingController();
  List<Map<String, dynamic>> _products = const <Map<String, dynamic>>[];
  bool _loading = true;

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
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.products();
    if (!mounted) {
      return;
    }
    setState(() {
      _products = rows;
      _loading = false;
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

  DraftItem? _itemFor(String? id, String name) {
    for (final DraftItem item in widget.draft.items) {
      if (item.productId == id && item.name == name) {
        return item;
      }
    }
    return null;
  }

  void _add(Map<String, dynamic> p) {
    final String? id = p['id']?.toString();
    final String name = (p['name'] ?? '').toString();
    setState(() {
      final DraftItem? existing = _itemFor(id, name);
      if (existing != null) {
        if (existing.quantity < 99) {
          existing.quantity += 1;
        }
      } else {
        widget.draft.items.add(DraftItem(
          productId: id,
          name: name,
          unitPrice: ((p['price'] as num?) ?? 0).toDouble(),
        ));
      }
    });
  }

  void _remove(DraftItem item) {
    setState(() {
      if (item.quantity > 1) {
        item.quantity -= 1;
      } else {
        widget.draft.items.remove(item);
      }
    });
  }

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'address-step'),
        builder: (BuildContext context) => AddressScreen(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double total = widget.draft.itemsTotal;
    return MintScaffold(
      appBar: AppBar(title: const Text('أدوية ومستلزمات')),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              physics: const BouncingScrollPhysics(),
              children: <Widget>[
                Text('محتاج حاجة مع الزيارة؟',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'تقدر تضيف أدوية ومستلزمات وهتيجي مع الممرض. الخطوة دي اختيارية.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onChanged: (String value) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'دوّر — شاش، سرنجة، محلول…',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                  )
                else if (_visible.isEmpty)
                  const EmptyState(
                    icon: Icons.shopping_bag_outlined,
                    title: 'مفيش نتايج',
                    message: 'جرب كلمة تانية.',
                  )
                else
                  ..._visible.map((Map<String, dynamic> p) {
                    final DraftItem? chosen =
                        _itemFor(p['id']?.toString(), (p['name'] ?? '').toString());
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    (p['name'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  Text(
                                    '${(p['category'] ?? '').toString()} · ${money(((p['price'] as num?) ?? 0).toDouble())}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (chosen == null)
                              IconButton(
                                onPressed: () => _add(p),
                                icon: const Icon(Icons.add_circle_outline_rounded,
                                    color: AppColors.goldDark),
                              )
                            else
                              Row(
                                children: <Widget>[
                                  IconButton(
                                    onPressed: () => _remove(chosen),
                                    icon: const Icon(Icons.remove_circle_outline_rounded,
                                        color: AppColors.muted),
                                  ),
                                  Text(
                                    '${chosen.quantity}',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _add(p),
                                    icon: const Icon(Icons.add_circle_outline_rounded,
                                        color: AppColors.goldDark),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                if (widget.draft.items.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('اللي اختارته',
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 6),
                        ...widget.draft.items.map((DraftItem item) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${item.name} × ${item.quantity}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  Text(
                                    money(item.lineTotal),
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                        const Divider(height: 18),
                        Row(
                          children: <Widget>[
                            const Expanded(
                              child: Text(
                                'إجمالي المستلزمات',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              money(total),
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.goldDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  PrimaryButton(
                    label: widget.draft.items.isEmpty
                        ? 'من غير مستلزمات — كمّل'
                        : 'كمّل · ${money(total)}',
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
