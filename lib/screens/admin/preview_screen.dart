import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/app_colors.dart';
import '../../utils/preview.dart';
import '../../widgets/common.dart';
import '../client/client_home_screen.dart';

/// معاينة المشرف: اختيار «معاينة المريض» أو «معاينة الممرض»، والاتنين
/// للقراءة بس تحت شريط ذهبي. الرجوع للأدمن من غير أي خروج من الحساب.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  /// menu | patient | nurse
  String _stage = 'menu';

  static void _noop() {}

  @override
  void initState() {
    super.initState();
    PreviewMode.active = true;
  }

  @override
  void dispose() {
    PreviewMode.active = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              color: AppColors.gold,
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.visibility_outlined, size: 18, color: AppColors.navy),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'معاينة — مفيش أي طلب بيتحجز أو بيتحفظ',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  if (_stage != 'menu')
                    TextButton(
                      onPressed: () => setState(() => _stage = 'menu'),
                      child: const Text(
                        'المعاينات',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'رجوع للأدمن',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (_stage) {
                'patient' => const ClientHomeScreen(onOpenOrders: _noop),
                'nurse' => const _NursePreview(),
                _ => _PreviewMenu(
                    onPatient: () => setState(() => _stage = 'patient'),
                    onNurse: () => setState(() => _stage = 'nurse'),
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// اختيار المعاينة: المريض ولا الممرض.
class _PreviewMenu extends StatelessWidget {
  const _PreviewMenu({required this.onPatient, required this.onNurse});

  final VoidCallback onPatient;
  final VoidCallback onNurse;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: <Widget>[
        Text('تعاين إيه؟', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'اختار الشاشة اللي عايز تشوفها زي ما المستخدم بيشوفها.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        _ChoiceCard(
          title: 'معاينة المريض',
          subtitle: 'الخدمات والأسعار، وطلب زيارة من غير ما يتحفظ',
          icon: Icons.person_outline_rounded,
          onTap: onPatient,
        ),
        const SizedBox(height: 12),
        _ChoiceCard(
          title: 'معاينة الممرض',
          subtitle: 'لوحة الطلبات، كارت الطلب قبل الاستلام، والطلب اللي اتاخد',
          icon: Icons.medical_services_outlined,
          onTap: onNurse,
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line, width: 1.3),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: AppColors.goldDark, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// شاشة الممرض في المعاينة: لوحة الطلبات، كارت قبل الاستلام، وكارت بعد الاستلام.
class _NursePreview extends StatelessWidget {
  const _NursePreview();

  static void _blocked(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('معاينة — مفيش أي حاجة بتتحفظ.')),
    );
  }

  static Future<void> _openMap(BuildContext context) async {
    final Uri uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('الجيزة المهندسين شارع ٣٠ مارس')}',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        _blocked(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('شاشة الممرض', style: Theme.of(context).textTheme.headlineMedium),
                  Text(
                    'معاينة للقراءة بس — الأزرار مش بتنفذ حاجة',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Switch(value: true, onChanged: (bool v) => _blocked(context)),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Row(
            children: <Widget>[
              const Icon(Icons.wb_sunny_outlined, size: 18, color: AppColors.goldDark),
              const SizedBox(width: 8),
              Text(
                'متاحة للعمل — طلبات النهارده ٣',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionTitle(title: 'طلبات جديدة في محافظتك'),
        const SizedBox(height: 8),
        _PendingCard(
          governorate: 'الجيزة · المهندسين',
          service: 'غيار جروح',
          distance: '2.4 كم',
          onClaim: () => _blocked(context),
        ),
        const SizedBox(height: 10),
        _PendingCard(
          governorate: 'الجيزة · الدقي',
          service: 'حقن ومحاليل',
          distance: '4.1 كم',
          onClaim: () => _blocked(context),
        ),
        const SizedBox(height: 8),
        const Text(
          'قبل ما تستلم الطلب، الممرضة بتشوف المحافظة والخدمة والمسافة بس. '
          'اسم المريض وتليفونه وعنوانه بيظهروا بعد الاستلام.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11,
            height: 1.6,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle(title: 'طلباتي'),
        const SizedBox(height: 8),
        _ClaimedCard(
          patient: 'فهد محمد',
          phone: '01066277398',
          service: 'تمريض عام',
          address: 'الجيزة · المهندسين · شارع ٣٠ مارس، الدور ٤',
          onMap: () => _openMap(context),
          onCall: () => _blocked(context),
          onComplete: () => _blocked(context),
        ),
      ],
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.governorate,
    required this.service,
    required this.distance,
    required this.onClaim,
  });

  final String governorate;
  final String service;
  final String distance;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(service, style: Theme.of(context).textTheme.titleMedium),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  distance,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.goldDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(Icons.place_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(governorate, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(
                'بيانات المريض بتظهر بعد الاستلام',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          PrimaryButton(label: 'استلم الطلب', onPressed: onClaim),
        ],
      ),
    );
  }
}

class _ClaimedCard extends StatelessWidget {
  const _ClaimedCard({
    required this.patient,
    required this.phone,
    required this.service,
    required this.address,
    required this.onMap,
    required this.onCall,
    required this.onComplete,
  });

  final String patient;
  final String phone;
  final String service;
  final String address;
  final VoidCallback onMap;
  final VoidCallback onCall;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('$service · $patient', style: Theme.of(context).textTheme.titleMedium),
              ),
              const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.green),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(Icons.phone_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(phone, style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              TextButton(onPressed: onCall, child: const Text('اتصل')),
            ],
          ),
          Row(
            children: <Widget>[
              const Icon(Icons.home_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(address, style: Theme.of(context).textTheme.bodySmall),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SecondaryButton(
            label: 'افتح الخريطة',
            icon: Icons.map_outlined,
            onPressed: onMap,
          ),
          const SizedBox(height: 8),
          PrimaryButton(label: 'خلّص الزيارة', onPressed: onComplete),
        ],
      ),
    );
  }
}
