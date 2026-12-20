import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/location.dart';
import '../../widgets/common.dart';
import 'draft.dart';
import 'map_pick_screen.dart';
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
  LatLng? _pin;

  Future<void> _openMap() async {
    final String governorate = widget.draft.governorate ?? '';
    final LatLng? picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute<LatLng>(
        builder: (BuildContext context) =>
            MapPickScreen(governorate: governorate, initial: _pin),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _pin = picked);
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final ServiceItem? service = widget.draft.service;
    final DateTime? day = widget.draft.day;
    final String? slot = widget.draft.slot;
    final String? governorate = widget.draft.governorate;
    if (service == null || day == null || slot == null || governorate == null) {
      return;
    }

    setState(() => _saving = true);
    // الموقع اللي المريض أكده على الخريطة هو اللي بيتحفظ. لو لسه ما حددش،
    // بنحاول ناخد موقع الجهاز. لو الإذن مرفوض، الطلب بيكمل بالعنوان المكتوب.
    LatLng? pin = _pin;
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
      address: widget.draft.address,
      day: day,
      slot: slot,
      notes: _notes.text.trim(),
      lat: pin?.latitude,
      lng: pin?.longitude,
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
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.map_outlined, color: AppColors.goldDark, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'موقع الزيارة على الخريطة',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _pin == null
                      ? 'لسه ما حددتش الموقع. حدده على الخريطة عشان الممرض يلاقي البيت بسرعة.'
                      : 'الإحداثيات: ${_pin!.latitude.toStringAsFixed(5)}, ${_pin!.longitude.toStringAsFixed(5)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: _pin == null ? 'حدد موقعك على الخريطة' : 'تعديل الموقع',
                  icon: Icons.edit_location_alt_outlined,
                  onPressed: _saving ? null : _openMap,
                ),
              ],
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
