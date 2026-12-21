import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/geocode.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';
import 'draft.dart';
import 'service_pick_screen.dart';
import 'map_pick_screen.dart';
import 'time_screen.dart';

/// الخطوة ٢: المحافظة والعنوان.
class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key, required this.draft});

  final RequestDraft draft;

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final TextEditingController _address = TextEditingController();
  final TextEditingController _otherName = TextEditingController();
  final TextEditingController _otherPhone = TextEditingController();
  String? _governorate;
  String? _markaz;

  @override
  void initState() {
    super.initState();
    _address.text = widget.draft.address;
    _governorate = widget.draft.governorate;
    _markaz = widget.draft.markaz;
  }

  @override
  void dispose() {
    _address.dispose();
    _otherName.dispose();
    _otherPhone.dispose();
    super.dispose();
  }

  bool get _valid =>
      _governorate != null && _markaz != null && _address.text.trim().length >= 5;

  Future<void> _openMap() async {
    final LatLng? picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute<LatLng>(
        builder: (BuildContext context) => MapPickScreen(
          governorate: _governorate ?? '',
          initial: widget.draft.pin,
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        widget.draft.pin = picked;
        widget.draft.placeName = null;
      });
      // اسم المكان من الإحداثيات. لو فشل، بنكمل بالعنوان المكتوب.
      final String? name = await Geocoder.reverse(picked.latitude, picked.longitude);
      if (mounted && name != null) {
        final ({String? governorate, String? markaz}) resolved = resolvePlace(name);
        setState(() {
          widget.draft.placeName = name;
          _address.text = name;
          widget.draft.address = name;
          if (resolved.governorate != null && resolved.governorate != _governorate) {
            _governorate = resolved.governorate;
            _markaz = resolved.markaz;
          }
          widget.draft.destinationConfirmed = false;
        });
      }
    }
  }

  void _next() {
    final String typed = _address.text.trim();
    if (typed != widget.draft.confirmedAddress) {
      // العنوان المكتوب اتغيّر بعد آخر تأكيد.
      widget.draft.destinationConfirmed = false;
    }
    widget.draft
      ..governorate = _governorate
      ..markaz = _markaz
      ..address = typed;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext context) => TimeScreen(draft: widget.draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<String> active = state.governorates
        .where((Governorate g) => g.active)
        .map((Governorate g) => g.name)
        .toList();

    return RequestStepScaffold(
      title: 'مكان الزيارة',
      step: 2,
      actionLabel: 'كمّل',
      enabled: _valid,
      onAction: _next,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('الزيارة فين؟', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'العنوان بيوصل للممرض بعد ما يقبل الطلب.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          PickerField(
            label: 'المحافظة',
            value: _governorate,
            icon: Icons.place_outlined,
            placeholder: 'اختار المحافظة',
            onTap: () async {
              final String? picked = await showOptionSheet(
                context,
                title: 'المحافظة',
                options: active.isEmpty ? kGovernorates : active,
                selected: _governorate,
              );
              if (picked != null) {
                setState(() {
                  _governorate = picked;
                  _markaz = null;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          PickerField(
            label: 'المركز / القسم',
            value: _markaz,
            icon: Icons.location_city_outlined,
            placeholder: _governorate == null
                ? 'اختار المحافظة الأول'
                : 'اختار المركز',
            onTap: _governorate == null
                ? () {}
                : () async {
                    final String? picked = await showOptionSheet(
                      context,
                      title: 'المركز',
                      options: kMarkazByGovernorate[_governorate] ?? <String>[_governorate!],
                      selected: _markaz,
                    );
                    if (picked != null) {
                      setState(() => _markaz = picked);
                    }
                  },
          ),
          if (widget.draft.locationUpdated) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'إنت في مكان مختلف عن آخر عنوان — الموقع اتحدّث',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.goldDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => setState(() {
                      widget.draft.pin = widget.draft.previousPin;
                      widget.draft.placeName = widget.draft.previousPlace;
                      _address.text = widget.draft.previousAddress;
                      _governorate = widget.draft.previousGovernorate;
                      _markaz = widget.draft.previousMarkaz;
                      widget.draft.address = widget.draft.previousAddress;
                      widget.draft.governorate = widget.draft.previousGovernorate;
                      widget.draft.markaz = widget.draft.previousMarkaz;
                      widget.draft.locationUpdated = false;
                      // مجموعة متسقة من نفس العنوان القديم.
                      widget.draft.destinationConfirmed = true;
                      widget.draft.confirmedAddress = widget.draft.previousAddress;
                    }),
                    child: const Text('رجّع العنوان القديم'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: widget.draft.forSomeoneElse,
                  title: const Text(
                    'طلب لشخص تاني',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  subtitle: const Text(
                    'الاسم والتليفون للطلب ده بس، وبياناتك تفضل زي ما هي.',
                    style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.muted),
                  ),
                  onChanged: (bool value) => setState(() => widget.draft.forSomeoneElse = value),
                ),
                if (widget.draft.forSomeoneElse) ...<Widget>[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _otherName,
                    onChanged: (String value) => widget.draft.contactName = value,
                    decoration: const InputDecoration(labelText: 'اسم الشخص'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _otherPhone,
                    keyboardType: TextInputType.phone,
                    onChanged: (String value) => widget.draft.contactPhone = value,
                    decoration: const InputDecoration(labelText: 'تليفونه'),
                  ),
                ],
              ],
            ),
          ),
          if (AppScope.of(context).on('feature_gender')) ...<Widget>[
          const SizedBox(height: 16),
          const Text(
            'مين تحب يجي؟',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: <Widget>[
              for (final MapEntry<String, String> option in const <String, String>{
                'any': 'أي حد',
                'female': 'ممرضة',
                'male': 'ممرض',
              }.entries)
                ChoiceChip(
                  label: Text(option.value),
                  selected: widget.draft.preferredGender == option.key,
                  onSelected: (_) => setState(
                    () => widget.draft.preferredGender = option.key,
                  ),
                ),
            ],
          ),
          ],
          const SizedBox(height: 16),
          const Text(
            'العنوان بالتفصيل',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _address,
            maxLines: 3,
            onChanged: (String value) => setState(() {
              widget.draft.destinationConfirmed = false;
            }),
            decoration: const InputDecoration(
              hintText: 'اسم الشارع، رقم العمارة، الدور، علامة مميزة',
            ),
          ),
          if (AppScope.of(context).on('feature_map')) ...<Widget>[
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
                  widget.draft.pin == null
                      ? 'حدد البيت على الخريطة عشان الممرض يلاقيه بسرعة.'
                      : 'الموقع: ${widget.draft.placeName ?? 'الموقع على الخريطة'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: widget.draft.pin == null ? 'حدد موقعك على الخريطة' : 'تعديل الموقع',
                  icon: Icons.edit_location_alt_outlined,
                  onPressed: _openMap,
                ),
              ],
            ),
          ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: <Widget>[
                Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.goldDark),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'العنوان بيظهر للممرض اللي هيقبل الزيارة بس.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.goldDark,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
