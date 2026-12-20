import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'address_screen.dart';
import 'products_screen.dart';
import 'draft.dart';

/// الخطوة ١: اختيار الخدمة.
class ServicePickScreen extends StatefulWidget {
  const ServicePickScreen({super.key, this.initialServiceId});

  final String? initialServiceId;

  @override
  State<ServicePickScreen> createState() => _ServicePickScreenState();
}

class _ServicePickScreenState extends State<ServicePickScreen> {
  final RequestDraft _draft = RequestDraft();
  String? _selected;
  final TextEditingController _search = TextEditingController();
  String _category = 'الكل';
  List<ServiceItem> _remoteServices = const <ServiceItem>[];

  /// الخدمات بتيجي من جدول services في قاعدة البيانات، والكتالوج المحلي fallback.
  List<ServiceItem> get _all =>
      _remoteServices.isEmpty ? kAllServices : _remoteServices;

  Future<void> _loadServices() async {
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.services();
    if (!mounted) {
      return;
    }
    final List<ServiceItem> mapped = <ServiceItem>[];
    for (final Map<String, dynamic> r in rows) {
      if (r['active'] == false) {
        continue;
      }
      final String name = (r['name'] ?? '').toString();
      if (name.isEmpty) {
        continue;
      }
      final ServiceItem? local = kAllServices
          .where((ServiceItem s) => s.name == name)
          .cast<ServiceItem?>()
          .firstWhere((ServiceItem? s) => true, orElse: () => null);
      mapped.add(ServiceItem(
        id: (r['id'] ?? name).toString(),
        name: name,
        description: local?.description ?? 'خدمة',
        price: ((r['price'] as num?) ?? 0).round(),
        minutes: local?.minutes ?? 0,
        icon: local?.icon ?? Icons.medical_services_outlined,
        category: (r['category'] ?? local?.category ?? 'خدمات').toString(),
      ));
    }
    setState(() => _remoteServices = mapped);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final Set<String> set = <String>{'الكل'};
    for (final ServiceItem s in _all) {
      set.add(s.category);
    }
    return set.toList(growable: false);
  }

  List<ServiceItem> get _visible {
    final String q = _search.text.trim();
    return _all.where((ServiceItem s) {
      if (_category != 'الكل' && s.category != _category) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return s.name.contains(q) || s.description.contains(q);
    }).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _selected = widget.initialServiceId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadServices());
    if (_selected != null) {
      _draft.service = serviceById(_selected!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('اطلب زيارة')),
      body: Column(
        children: <Widget>[
          const _Steps(current: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              physics: const BouncingScrollPhysics(),
              children: <Widget>[
                Text('محتاج إيه؟', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'اختار الخدمة، والسعر ظاهر قبل ما تأكد.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onChanged: (String value) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'دوّر بالاسم — مثلاً CBC أو حقن',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: _categories
                        .map((String c) => Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: ChoiceChip(
                                label: Text(c),
                                selected: _category == c,
                                onSelected: (_) => setState(() => _category = c),
                              ),
                            ))
                        .toList(growable: false),
                  ),
                ),
                const SizedBox(height: 12),
                ..._visible.map((ServiceItem service) {
                  final bool selected = _selected == service.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      onTap: () => setState(() {
                        _selected = service.id;
                        _draft.service = service;
                      }),
                      borderColor: selected ? AppColors.gold : AppColors.line,
                      color: selected ? const Color(0xFFFDF8EE) : AppColors.white,
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: selected ? AppColors.goldSoft : AppColors.cream,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Icon(service.icon, color: AppColors.goldDark, size: 23),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  service.name,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  service.description,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  service.price == 0
                                      ? 'السعر بيتحدد بعد المراجعة'
                                      : service.minutes == 0
                                          ? money(service.price)
                                          : '${money(service.price)} · ${service.minutes} دقيقة',
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.goldDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selected ? AppColors.gold : AppColors.line,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          _BottomBar(
            label: 'كمّل',
            enabled: _selected != null,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  settings: const RouteSettings(name: 'address-step'),
                  builder: (BuildContext context) => ProductsScreen(draft: _draft),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// شريط الخطوات فوق.
class _Steps extends StatelessWidget {
  const _Steps({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    const List<String> labels = <String>['الخدمة', 'العنوان', 'الميعاد', 'المراجعة'];
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: List<Widget>.generate(labels.length, (int index) {
          final int step = index + 1;
          final bool done = step < current;
          final bool active = step == current;
          return Expanded(
            child: Column(
              children: <Widget>[
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.gold
                        : done
                            ? AppColors.navy
                            : AppColors.cream,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active || done ? Colors.transparent : AppColors.line,
                    ),
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded, size: 14, color: AppColors.white)
                      : Text(
                          '$step',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active ? AppColors.navyDeep : AppColors.muted,
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[index],
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? AppColors.navy : AppColors.muted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// شريط الزر اللي تحت.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: PrimaryButton(
          label: label,
          enabled: enabled,
          onPressed: enabled ? onPressed : null,
        ),
      ),
    );
  }
}

/// بيتشارك بين خطوات الطلب.
class RequestStepScaffold extends StatelessWidget {
  const RequestStepScaffold({
    super.key,
    required this.title,
    required this.step,
    required this.child,
    required this.actionLabel,
    required this.onAction,
    this.enabled = true,
  });

  final String title;
  final int step;
  final Widget child;
  final String actionLabel;
  final VoidCallback onAction;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: <Widget>[
          _Steps(current: step),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              physics: const BouncingScrollPhysics(),
              children: <Widget>[child],
            ),
          ),
          _BottomBar(label: actionLabel, enabled: enabled, onPressed: onAction),
        ],
      ),
    );
  }
}
