import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/location.dart';
import '../../utils/preview.dart';
import '../../widgets/common.dart';
import 'draft.dart';
import 'service_pick_screen.dart';
import 'tracking_screen.dart';

/// الخطوة ٤: مراجعة الطلب وتأكيده.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.draft});

  final RequestDraft draft;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final TextEditingController _notes = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// تأكيد الوجهة مرة واحدة: العنوان والموقع لازم يكونوا نفس الحاجة.
  Future<bool> _confirmDestination() async {
    final RequestDraft draft = widget.draft;
    if (draft.destinationConfirmed) {
      return true;
    }
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('المكان اللي هنروحه'),
        content: Text(
          draft.address.trim().isEmpty ? 'مفيش عنوان مكتوب — ارجع اكتب العنوان.' : draft.address,
          style: const TextStyle(fontFamily: 'Cairo', height: 1.6),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('تعديل'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok != true) {
      return false;
    }
    draft.destinationConfirmed = true;
    draft.confirmedAddress = draft.address.trim();
    if (mounted) {
      setState(() {});
    }
    return true;
  }

  Future<void> _confirm() async {
    final ServiceItem? service = widget.draft.service;
    final DateTime? day = widget.draft.day;
    final String? slot = widget.draft.slot;
    final String? governorate = widget.draft.governorate;
    if (service == null || day == null || slot == null || governorate == null) {
      return;
    }
    // لازم تأكيد الوجهة قبل الإرسال لو العنوان اتغيّر أو فاضي.
    if (!await _confirmDestination()) {
      return;
    }

    if (PreviewMode.active) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('دي معاينة — مفيش طلب بيتحفظ.')),
      );
      return;
    }
    setState(() => _saving = true);
    // الموقع اللي المريض أكده على الخريطة هو اللي بيتحفظ. لو لسه ما حددش،
    // بنحاول ناخد موقع الجهاز. لو الإذن مرفوض، الطلب بيكمل بالعنوان المكتوب.
    LatLng? pin = widget.draft.pin;
    if (pin == null) {
      final FixResult fix = await readFix();
      if (fix.fix != null) {
        pin = LatLng(fix.fix!.lat, fix.fix!.lng);
      }
    }
    if (!mounted) {
      return;
    }
    final AppState state = AppScope.read(context);
    final ServiceRequest request = await state.createRequest(
      service: service,
      governorate: governorate,
      markaz: widget.draft.markaz,
      placeName: widget.draft.placeName,
      address: widget.draft.confirmedAddress.trim().isEmpty
          ? widget.draft.address
          : widget.draft.confirmedAddress,
      day: day,
      slot: slot,
      notes: _notes.text.trim(),
      lat: pin?.latitude,
      lng: pin?.longitude,
      preferredGender: widget.draft.preferredGender,
      paymentMethod: widget.draft.paymentMethod,
      items: widget.draft.items,
      contactName: widget.draft.forSomeoneElse ? widget.draft.contactName : null,
      contactPhone: widget.draft.forSomeoneElse ? widget.draft.contactPhone : null,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => TrackingScreen(requestId: request.id),
      ),
      (Route<dynamic> route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final RequestDraft draft = widget.draft;
    final ServiceItem? service = draft.service;

    return RequestStepScaffold(
      title: 'مراجعة الطلب',
      step: 4,
      actionLabel: 'أكد الطلب',
      enabled: !_saving,
      onAction: _confirm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('راجع قبل ما تأكد', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'مفيش دفع دلوقتي — بتدفع بعد الزيارة.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Icon(service?.icon ?? Icons.medical_services_outlined,
                          color: AppColors.goldDark, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        service?.name ?? '—',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      money(service?.price ?? 0),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                InfoRow(
                  label: 'المحافظة',
                  value: draft.governorate ?? '—',
                  icon: Icons.place_outlined,
                ),
                InfoRow(
                  label: 'المركز',
                  value: draft.markaz ?? '—',
                  icon: Icons.location_city_outlined,
                ),
                InfoRow(
                  label: 'العنوان',
                  value: draft.address,
                  icon: Icons.home_outlined,
                ),
                InfoRow(
                  label: 'اليوم',
                  value: draft.day == null ? '—' : dayLabelLong(draft.day!),
                  icon: Icons.event_outlined,
                ),
                InfoRow(
                  label: 'الفترة',
                  value: draft.slot ?? '—',
                  icon: Icons.schedule_outlined,
                ),
                InfoRow(
                  label: 'المدة',
                  value: '${service?.minutes ?? 0} دقيقة',
                  icon: Icons.timer_outlined,
                ),
                if (widget.draft.items.isNotEmpty) ...<Widget>[
                  const Divider(height: 22),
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
                                fontWeight: FontWeight.w600,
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
                          'الإجمالي',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        money((service?.price ?? 0) + widget.draft.itemsTotal),
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldDark,
                        ),
                      ),
                    ],
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    widget.draft.items.isEmpty
                        ? 'السعر للخدمة فقط — الأدوية والمستلزمات على المريض.'
                        : 'السعر يشمل الخدمة والمستلزمات المطلوبة — أي أدوية إضافية على المريض.',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.muted,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                InfoRow(
                  label: 'الموقع على الخريطة',
                  value: widget.draft.pin == null
                      ? 'لم يتم تحديد الموقع'
                      : (widget.draft.placeName ?? 'الموقع على الخريطة'),
                  icon: Icons.map_outlined,
                ),
                const SizedBox(height: 8),
                SecondaryButton(
                  label: 'تعديل',
                  icon: Icons.edit_location_alt_outlined,
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).popUntil(
                            (Route<dynamic> route) => route.settings.name == 'address-step',
                          ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'هتدفع إزاي؟',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          ..._paymentOptions
              .where((_PaymentOption option) =>
                  AppScope.of(context).on('feature_payments') &&
                  AppScope.of(context).on('pay_${option.key}'))
              .map((_PaymentOption option) {
            final bool selected = widget.draft.paymentMethod == option.key;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _saving
                    ? null
                    : () => setState(() => widget.draft.paymentMethod = option.key),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFFDF8EE) : AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? AppColors.gold : AppColors.line,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(option.icon, size: 20, color: AppColors.goldDark),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              option.label,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            Text(option.hint, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected ? AppColors.gold : AppColors.line,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (widget.draft.paymentMethod != 'cash')
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Text(
                'الدفع بيترتب بعد الزيارة. الطلب هيفضل «الدفع لسه» لحد ما الإدارة تأكد التحصيل.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'ملاحظات للممرض (اختياري)',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'مثال: المريض بيمشي بصعوبة، الدور الرابع ومفيش أسانسير.',
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: <Widget>[
                Icon(Icons.info_outline_rounded, color: AppColors.gold, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'بعد التأكيد بندور على ممرض متاح، وهتلاقي كود وصول في شاشة التتبّع.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.goldSoft,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_saving) ...<Widget>[
            const SizedBox(height: 20),
            const Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.gold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentOption {
  const _PaymentOption(this.key, this.label, this.hint, this.icon);

  final String key;
  final String label;
  final String hint;
  final IconData icon;
}

const List<_PaymentOption> _paymentOptions = <_PaymentOption>[
  _PaymentOption('cash', 'كاش عند الزيارة', 'بتدفع للممرض نقدًا بعد الزيارة.', Icons.payments_outlined),
  _PaymentOption('wallet', 'محفظة موبايل', 'بعد الزيارة، الإدارة بتبعتلك طريقة التحويل.', Icons.smartphone_outlined),
  _PaymentOption('instapay', 'إنستا باي', 'بعد الزيارة، الإدارة بتبعتلك طريقة التحويل.', Icons.account_balance_outlined),
  _PaymentOption('visa', 'فيزا', 'بعد الزيارة، الإدارة بتبعتلك طريقة الدفع.', Icons.credit_card_outlined),
];
