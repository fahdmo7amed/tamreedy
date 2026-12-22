import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../data/catalog.dart';
import '../../data/patient_profile.dart';
import '../../widgets/common.dart';
import '../../widgets/version_label.dart';
import '../role_choice_screen.dart';

/// حساب العميل.
class ClientAccountScreen extends StatelessWidget {
  const ClientAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppUser? user = state.user;
    final int total = state.clientRequests.length;
    final int done = state.clientRequests
        .where((ServiceRequest r) => r.status == RequestStatus.completed)
        .length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          Text('حسابي', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text(
                    initials(user?.name ?? ''),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user?.name ?? '—',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+20 ${user?.phone ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(child: _StatCard(label: 'كل الطلبات', value: '$total')),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(label: 'زيارات خلصت', value: '$done')),
            ],
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('بياناتي المحفوظة', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'بتتعبى لوحدها في كل طلب جديد. عدّلها وقت ما تحب.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                InfoRow(label: 'الاسم', value: (state.patientProfile?.name ?? user?.name) ?? '—'),
                InfoRow(label: 'التليفون', value: (state.patientProfile?.phone ?? user?.phone) ?? '—'),
                InfoRow(label: 'المحافظة', value: state.patientProfile?.governorate ?? '—'),
                InfoRow(label: 'المركز', value: state.patientProfile?.markaz ?? '—'),
                InfoRow(label: 'العنوان', value: state.patientProfile?.address ?? '—'),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'تعديل البيانات',
                  icon: Icons.edit_outlined,
                  onPressed: () => _editDetails(context, state),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('آخر طلباتي', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                if (state.clientRequests.isEmpty)
                  Text('مفيش طلبات لسه.', style: Theme.of(context).textTheme.bodySmall)
                else
                  ...state.clientRequests.take(5).map((ServiceRequest r) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '${r.serviceName} · ${requestStatusLabel(r.status)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Text(
                              money(r.grandTotal),
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _MenuRow(
                  icon: Icons.support_agent_rounded,
                  title: 'تواصل مع الدعم',
                  onTap: () => _showInfo(context, 'الدعم', 'فريق تمريضي متاح ٢٤ ساعة. رقم الدعم هيتضاف قبل النشر.'),
                ),
                const Divider(height: 1),
                _MenuRow(
                  icon: Icons.info_outline_rounded,
                  title: 'عن التطبيق',
                  onTap: () => _showInfo(
                    context,
                    'عن تمريضي',
                    'تمريضي تطبيق رعاية تمريضية منزلية. النسخة دي محلية للتجربة: البيانات على الجهاز، ومفيش دفع حقيقي.',
                  ),
                ),
                const Divider(height: 1),
                _MenuRow(
                  icon: Icons.lock_reset_rounded,
                  title: 'تغيير كلمة السر',
                  onTap: () => _changePassword(context, state),
                ),
                const Divider(height: 1),
                _MenuRow(
                  icon: Icons.logout_rounded,
                  title: 'تسجيل خروج',
                  danger: true,
                  onTap: () async {
                    await state.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) => const RoleChoiceScreen(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Center(child: VersionLabel()),
        ],
      ),
    );
  }

  /// تغيير كلمة السر من داخل التطبيق (بعد لينك استعادة الباسورد مثلاً).
  Future<void> _changePassword(BuildContext context, AppState state) async {
    final TextEditingController fresh = TextEditingController();
    final bool? save = await showDialog<bool>(
      context: context,
      builder: (BuildContext c) => AlertDialog(
        title: const Text('كلمة السر الجديدة'),
        content: TextField(
          controller: fresh,
          obscureText: true,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: '٦ حروف على الأقل'),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('حفظ')),
        ],
      ),
    );
    if (save != true) {
      return;
    }
    if (fresh.text.trim().length < 6) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('كلمة السر ٦ حروف على الأقل.')),
        );
      }
      return;
    }
    try {
      await state.remote.updatePassword(fresh.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتغيرت كلمة السر.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error'.replaceFirst('BackendUnavailable: ', ''))),
        );
      }
    }
  }

  List<String> _markazOptions(String? governorate) {
    if (governorate == null) {
      return const <String>[];
    }
    return kMarkazByGovernorate[governorate] ?? <String>[governorate];
  }

  Future<void> _editDetails(BuildContext context, AppState state) async {
    final PatientProfile? saved = state.patientProfile;
    final TextEditingController name = TextEditingController(text: saved?.name ?? state.user?.name ?? '');
    final TextEditingController phone = TextEditingController(text: saved?.phone ?? state.user?.phone ?? '');
    final TextEditingController address = TextEditingController(text: saved?.address ?? '');
    String? governorate = saved?.governorate;
    String? markaz = saved?.markaz;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('بياناتي'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'التليفون'),
              ),
              DropdownButtonFormField<String>(
                initialValue: governorate,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المحافظة'),
                items: kGovernorates
                    .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                    .toList(growable: false),
                onChanged: (String? value) => governorate = value,
              ),
              DropdownButtonFormField<String>(
                initialValue: markaz,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المركز'),
                items: _markazOptions(governorate)
                    .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                    .toList(growable: false),
                onChanged: (String? value) => markaz = value,
              ),
              TextField(
                controller: address,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'العنوان'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    final PatientProfile next = PatientProfile(
      deviceId: saved?.deviceId ?? PatientProfile.newDeviceId(),
      name: name.text.trim().isEmpty ? (saved?.name ?? '') : name.text.trim(),
      phone: phone.text.trim().isEmpty ? (saved?.phone ?? '') : phone.text.trim(),
      governorate: governorate,
      markaz: markaz,
      address: address.text.trim(),
      pinLat: saved?.pinLat,
      pinLng: saved?.pinLng,
      placeName: saved?.placeName,
    );
    await state.savePatientProfile(next);
  }

  void _showInfo(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: const TextStyle(fontFamily: 'Cairo', fontSize: 17)),
        content: Text(message, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, height: 1.7)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('تمام', style: TextStyle(fontFamily: 'Cairo', color: AppColors.navy)),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? AppColors.red : AppColors.navy;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 13, color: AppColors.muted),
    );
  }
}
