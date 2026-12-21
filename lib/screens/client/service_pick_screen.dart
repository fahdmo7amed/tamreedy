import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../data/patient_profile.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/geocode.dart';
import '../../utils/location.dart';
import '../../widgets/common.dart';
import 'address_screen.dart';
import 'products_screen.dart';
import 'draft.dart';

/// الخطوة ١: اختيار الخدمة.
class ServicePickScreen extends StatefulWidget {
  const ServicePickScreen({
    super.key,
    this.initialServiceId,
    this.initialSection = 'nursing_general',
    this.initialProduct,
  });

  final String? initialServiceId;
  final String initialSection;

  /// بند جاي من كتالوج الأدوية: بيتضاف للمسودة وبيبدأ الطلب بيه.
  final Map<String, dynamic>? initialProduct;

  @override
  State<ServicePickScreen> createState() => _ServicePickScreenState();
}

class _ServicePickScreenState extends State<ServicePickScreen> {
  final RequestDraft _draft = RequestDraft();
  String? _selected;
  final TextEditingController _search = TextEditingController();
  String _category = 'الكل';
  List<ServiceItem> _remoteServices = const <ServiceItem>[];
  final Map<String, String> _sections = <String, String>{};
  late String _section = widget.initialSection;
  bool _loading = true;
  bool _failed = false;

  /// الخدمات بتيجي من جدول services في قاعدة البيانات، والكتالوج المحلي fallback.
  List<ServiceItem> get _all =>
      _remoteServices;

  /// لو الجهاز بعيد عن آخر عنوان بأكتر من كيلومتر، الموقع بيتحدّث تلقائيًا.
  Future<void> _maybeUpdateLocation() async {
    final LatLng? savedPin = _draft.pin;
    if (savedPin == null) {
      return;
    }
    final FixResult fix = await readFix();
    final Fix? current = fix.fix;
    if (current == null || !mounted) {
      // مفيش موقع: نسيب العنوان القديم من غير أي كلام.
      return;
    }
    final LatLng now = LatLng(current.lat, current.lng);
    final double meters =
        const Distance().as(LengthUnit.Meter, savedPin, now);
    if (meters <= 1000) {
      return;
    }
    // العنوان والمحافظة/المركز لازم يمشوا مع الموقع الجديد، وإلا بيبقى فيه عنوانين.
    final String? place = await Geocoder.reverse(now.latitude, now.longitude);
    if (!mounted) {
      return;
    }
    final ({String? governorate, String? markaz}) resolved = resolvePlace(place);
    setState(() {
      _draft.previousPin = savedPin;
      _draft.previousPlace = _draft.placeName;
      _draft.previousAddress = _draft.address;
      _draft.previousGovernorate = _draft.governorate;
      _draft.previousMarkaz = _draft.markaz;
      _draft.pin = now;
      _draft.placeName = place;
      _draft.address = place ?? '';
      if (resolved.governorate != null && resolved.governorate != _draft.governorate) {
        _draft.governorate = resolved.governorate;
        _draft.markaz = resolved.markaz;
      }
      _draft.locationUpdated = true;
      _draft.destinationConfirmed = false;
    });
  }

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
      _sections[(r['id'] ?? name).toString()] = serviceSection(r);
      mapped.add(serviceItemFromRow(r));
    }
    setState(() {
      _loading = false;
      _failed = mapped.isEmpty;
      _remoteServices = mapped;
      if (_selected != null) {
        for (final ServiceItem item in mapped) {
          if (item.id == _selected) {
            _draft.service = item;
            break;
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _kindOf(ServiceItem s) {
    final String? remote = _sections[s.id];
    if (remote != null) {
      return remote;
    }
    return s.category == 'تمريض' ? 'nursing_general' : 'lab';
  }

  /// خدمات القسم الحالي بس (تمريض أو تحاليل).
  List<ServiceItem> get _sectionItems =>
      _all.where((ServiceItem s) => _kindOf(s) == _section).toList(growable: false);

  List<String> get _categories {
    final Set<String> set = <String>{'الكل'};
    for (final ServiceItem s in _sectionItems) {
      set.add(s.category);
    }
    return set.toList(growable: false);
  }

  List<ServiceItem> get _visible {
    final String q = _search.text.trim();
    return _sectionItems.where((ServiceItem s) {
      if (_section == 'lab' && _category != 'الكل' && s.category != _category) {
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
    // تعبئة من بيانات المريض المحفوظة على الجهاز.
    final PatientProfile? saved = AppScope.read(context).patientProfile;
    if (saved != null) {
      _draft.governorate ??= saved.governorate;
      _draft.markaz ??= saved.markaz;
      if (_draft.address.isEmpty) {
        _draft.address = saved.address ?? '';
      }
      if (_draft.pin == null && saved.pinLat != null && saved.pinLng != null) {
        _draft.pin = LatLng(saved.pinLat!, saved.pinLng!);
        _draft.placeName = saved.placeName;
      }
    }
    final Map<String, dynamic>? product = widget.initialProduct;
    if (product != null) {
      _draft.items.add(DraftItem(
        productId: product['product_id']?.toString(),
        name: (product['name'] ?? '').toString(),
        unitPrice: ((product['unit_price'] as num?) ?? 0).toDouble(),
        quantity: ((product['quantity'] as num?) ?? 1).toInt(),
      ));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadServices();
      _maybeUpdateLocation();
    });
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
                Row(
                  children: <Widget>[
                    for (final List<String> sec in const <List<String>>[
                      <String>['nursing_general', 'تمريض عام'],
                      <String>['lab', 'تحاليل'],
                      <String>['elderly', 'كبار السن'],
                    ])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _section = sec[0];
                              _category = 'الكل';
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _section == sec[0] ? AppColors.navy : AppColors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _section == sec[0] ? AppColors.navy : AppColors.line,
                                ),
                              ),
                              child: Text(
                                sec[1],
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _section == sec[0] ? AppColors.white : AppColors.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onChanged: (String value) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: _section == 'lab'
                        ? 'دوّر بالاسم — مثلاً CBC أو فيتامين د'
                        : 'دوّر بالاسم — مثلاً حقن أو رعاية مسنين',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                if (_section == 'lab')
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
                          'مش قادرين نجيب الخدمات دلوقتي.',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 13, color: AppColors.navy),
                        ),
                        const SizedBox(height: 8),
                        SecondaryButton(
                          label: 'جرب تاني',
                          icon: Icons.refresh_rounded,
                          onPressed: () => _loadServices(),
                        ),
                      ],
                    ),
                  )
                else if (_visible.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'مفيش نتايج',
                    message: 'جرب كلمة تانية أو غيّر القسم.',
                  ),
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
                  builder: (BuildContext context) =>
                      AppScope.of(context).on('feature_supplies')
                          ? ProductsScreen(draft: _draft)
                          : AddressScreen(draft: _draft),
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
