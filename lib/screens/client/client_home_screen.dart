import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/version_label.dart';
import 'products_catalog_screen.dart';
import 'service_pick_screen.dart';
import 'tracking_screen.dart';

/// رئيسية العميل: الترحيب، الخدمات وأسعارها، والزيارة الجارية.
class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key, required this.onOpenOrders});

  final VoidCallback onOpenOrders;

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  List<ServiceItem> _nursing = const <ServiceItem>[];
  List<ServiceItem> _labs = const <ServiceItem>[];
  List<ServiceItem> _elderly = const <ServiceItem>[];
  int _productCount = 0;
  int _productMinPrice = 0;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.services();
    if (!mounted) {
      return;
    }
    final List<Map<String, dynamic>> products = await remote.products();
    if (!mounted) {
      return;
    }
    final List<ServiceItem> nursing = <ServiceItem>[];
    final List<ServiceItem> labs = <ServiceItem>[];
    final List<ServiceItem> elderly = <ServiceItem>[];
    for (final Map<String, dynamic> r in rows) {
      if (r['active'] == false) {
        continue;
      }
      final ServiceItem item = serviceItemFromRow(r);
      if (item.name.isEmpty) {
        continue;
      }
      switch (serviceSection(r)) {
        case 'lab':
          labs.add(item);
        case 'elderly':
          elderly.add(item);
        default:
          nursing.add(item);
      }
    }
    int minPrice = 0;
    for (final Map<String, dynamic> p in products) {
      final int price = ((p['price'] as num?) ?? 0).round();
      if (price > 0 && (minPrice == 0 || price < minPrice)) {
        minPrice = price;
      }
    }
    setState(() {
      _nursing = nursing;
      _labs = labs;
      _elderly = elderly;
      _productCount = products.length;
      _productMinPrice = minPrice;
      _loading = false;
      _failed = nursing.isEmpty && labs.isEmpty && elderly.isEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppUser? user = state.user;
    final ServiceRequest? active = state.clientRequests
        .where((ServiceRequest r) => r.isOpen)
        .cast<ServiceRequest?>()
        .firstWhere((ServiceRequest? r) => true, orElse: () => null);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'أهلاً ${user?.name.split(' ').first ?? ''}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      'محتاج رعاية النهاردة؟',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Icon(Icons.notifications_none_rounded, color: AppColors.navy),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _HeroCard(
            onRequest: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (BuildContext context) => const ServicePickScreen()),
            ),
          ),
          if (active != null) ...<Widget>[
            const SizedBox(height: 18),
            SectionTitle(
              title: 'زيارة جارية',
              action: 'كل الطلبات',
              onAction: widget.onOpenOrders,
            ),
            _ActiveVisitCard(
              request: active,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext context) => TrackingScreen(requestId: active.id),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const SectionTitle(title: 'اختار القسم'),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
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
                  SecondaryButton(label: 'جرب تاني', icon: Icons.refresh_rounded, onPressed: _load),
                ],
              ),
            )
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
              children: <Widget>[
                if (state.on('section_nursing'))
                _CategoryCard(
                  icon: Icons.medical_services_outlined,
                  title: 'تمريض عام',
                  subtitle: _summary(_nursing),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const ServicePickScreen(initialSection: 'nursing_general'),
                    ),
                  ),
                ),
                if (state.on('section_lab'))
                _CategoryCard(
                  icon: Icons.science_outlined,
                  title: 'تحاليل منزلية',
                  subtitle: _summary(_labs),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const ServicePickScreen(initialSection: 'lab'),
                    ),
                  ),
                ),
                if (state.on('section_elderly'))
                _CategoryCard(
                  icon: Icons.elderly_outlined,
                  title: 'رعاية كبار السن',
                  subtitle: _summary(_elderly),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const ServicePickScreen(initialSection: 'elderly'),
                    ),
                  ),
                ),
                if (state.on('section_products'))
                _CategoryCard(
                  icon: Icons.medication_outlined,
                  title: 'الأدوية والأدوات',
                  subtitle: _productCount == 0
                      ? 'لسه مفيش بنود'
                      : '$_productCount بند · من ${money(_productMinPrice)}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) => const ProductsCatalogScreen(),
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          const SectionTitle(title: 'ليه تمريضي'),
          const AppCard(
            child: Column(
              children: <Widget>[
                _TrustRow(icon: Icons.verified_user_outlined, title: 'ممرضين مرخّصين', subtitle: 'كل ممرض بيعدي على التوثيق الأول'),
                Divider(height: 22),
                _TrustRow(icon: Icons.payments_outlined, title: 'الدفع بعد الزيارة', subtitle: 'بتدفع كاش للممرض بعد ما يخلّص'),
                Divider(height: 22),
                _TrustRow(icon: Icons.support_agent_rounded, title: 'متابعة ٢٤ ساعة', subtitle: 'فريق الدعم معاك في أي وقت'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Center(child: VersionLabel(small: true)),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'نسخة تجريبية محلية — البيانات على الجهاز ده بس.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onRequest});

  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[AppColors.navy, AppColors.navySoft],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x330B2A4E), blurRadius: 20, offset: Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0x1FC8933A),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0x66C8933A)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.bolt_rounded, size: 14, color: AppColors.gold),
                SizedBox(width: 4),
                Text(
                  'ممرض في نفس اليوم',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.goldSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'رعاية تمريضية في بيتك',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'ممرض مرخّص يوصلك في الميعاد اللي تختاره، وتدفع بعد الزيارة.',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.goldSoft, height: 1.6),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onRequest,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.navyDeep,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                textStyle: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('اطلب زيارة'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveVisitCard extends StatelessWidget {
  const _ActiveVisitCard({required this.request, required this.onTap});

  final ServiceRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: AppColors.gold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.local_hospital_outlined, color: AppColors.gold, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  request.serviceName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(status: request.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${relativeDayLabel(request.day)} · ${request.slot}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          const Row(
            children: <Widget>[
              Text(
                'تتبّع الزيارة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.arrow_back_rounded, size: 16, color: AppColors.navy),
            ],
          ),
        ],
      ),
    );
  }
}

String _summary(List<ServiceItem> items) {
  if (items.isEmpty) {
    return 'لسه مفيش خدمات';
  }
  int minPrice = 0;
  for (final ServiceItem i in items) {
    if (i.price > 0 && (minPrice == 0 || i.price < minPrice)) {
      minPrice = i.price;
    }
  }
  final String from = minPrice == 0 ? '' : ' · من ${money(minPrice)}';
  return '${items.length} خدمة$from';
}

/// كارت قسم في الرئيسية: نفس شكل كروت الخدمة.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: AppColors.goldDark, size: 21),
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.goldDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service, required this.onTap});

  final ServiceItem service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(service.icon, color: AppColors.goldDark, size: 21),
          ),
          const Spacer(),
          Text(
            service.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            money(service.price),
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.goldDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, color: AppColors.gold, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
