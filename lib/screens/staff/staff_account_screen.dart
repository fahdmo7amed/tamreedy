import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../admin/preview_screen.dart';
import '../role_choice_screen.dart';

/// «حسابي» للطاقم: صورة شخصية، بيانات الحساب، متوسط التقييم، وخروج.
class StaffAccountScreen extends StatefulWidget {
  const StaffAccountScreen({super.key, this.adminMode = false, this.supportMode = false});

  final bool adminMode;

  /// حساب خدمة العملاء: مفيش صورة ولا تقييم ولا مستحقات.
  final bool supportMode;

  @override
  State<StaffAccountScreen> createState() => _StaffAccountScreenState();
}

class _StaffAccountScreenState extends State<StaffAccountScreen> {
  int _reload = 0;
  bool _uploading = false;

  Future<void> _changePhoto(StaffProfile profile) async {
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final XFile? file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (file == null) {
        return;
      }
      final Uint8List bytes = await file.readAsBytes();
      setState(() => _uploading = true);
      final String path =
          await remote.uploadNurseImage(userId: profile.userId, kind: 'avatar', bytes: bytes);
      await remote.setMyIds(avatarPath: path);
      if (mounted) {
        setState(() {
          _uploading = false;
          _reload++;
        });
      }
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      if (mounted) {
        setState(() => _uploading = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  Future<void> _editProfile(StaffProfile profile) async {
    final TextEditingController name = TextEditingController(text: profile.fullName);
    final TextEditingController phone = TextEditingController(text: profile.phone);
    String governorate = profile.governorate.isEmpty ? 'القاهرة' : profile.governorate;
    String? markaz = profile.markaz;
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('تعديل بياناتي'),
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
                value: governorate,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المحافظة'),
                items: kGovernorates
                    .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                    .toList(growable: false),
                onChanged: (String? value) => governorate = value ?? governorate,
              ),
              DropdownButtonFormField<String>(
                value: markaz,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المركز'),
                items: (kMarkazByGovernorate[governorate] ?? <String>[governorate])
                    .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                    .toList(growable: false),
                onChanged: (String? value) => markaz = value,
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('حفظ')),
        ],
      ),
    );
    if (saved != true) {
      return;
    }
    if (name.text.trim().isEmpty || phone.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('الاسم والتليفون مطلوبين.')));
      return;
    }
    try {
      final bool ok = await remote.updateMyProfile(
        fullName: name.text.trim(),
        phone: phone.text.trim(),
        governorate: governorate,
        markaz: markaz,
      );
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'اتحفظ' : 'مش قادرين نحفظ')));
      if (mounted && ok) {
        setState(() => _reload++);
      }
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _changePassword() async {
    final TextEditingController oldPass = TextEditingController();
    final TextEditingController newPass = TextEditingController();
    final TextEditingController confirmPass = TextEditingController();
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('تغيير كلمة السر'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: oldPass,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'كلمة السر القديمة'),
              ),
              TextField(
                controller: newPass,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'كلمة السر الجديدة'),
              ),
              TextField(
                controller: confirmPass,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'أكد كلمة السر الجديدة'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('احفظ')),
        ],
      ),
    );
    if (saved != true) {
      return;
    }
    if (oldPass.text.isEmpty || newPass.text.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('اكتب كلمة السر القديمة والجديدة.')));
      return;
    }
    if (newPass.text.length < 6) {
      messenger.showSnackBar(const SnackBar(content: Text('كلمة السر الجديدة لازم ٦ حروف على الأقل.')));
      return;
    }
    if (newPass.text != confirmPass.text) {
      messenger.showSnackBar(const SnackBar(content: Text('كلمة السر الجديدة مش متطابقة.')));
      return;
    }
    try {
      await remote.changePassword(oldPassword: oldPass.text, newPassword: newPass.text);
      messenger.showSnackBar(const SnackBar(content: Text('كلمة السر اتغيرت')));
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('متأكد إنك عايز تخرج؟'),
        content: const Text('هتحتاج تسجل دخول تاني في المرة الجاية.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('أيوه، اخرج'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) {
      return;
    }
    final AppState state = AppScope.read(context);
    await state.remote.signOut();
    await state.signOut();
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (BuildContext context) => const RoleChoiceScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final RemoteRequests remote = state.remote;
    return ListView(
      key: ValueKey<int>(_reload),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        Text('حسابي', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          widget.adminMode
              ? 'حساب المشرف'
              : widget.supportMode
                  ? 'حساب خدمة العملاء'
                  : 'حساب الممرض',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        FutureBuilder<StaffProfile?>(
          future: remote.currentProfile(),
          builder: (BuildContext context, AsyncSnapshot<StaffProfile?> snapshot) {
            final StaffProfile? profile = snapshot.data;
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (!widget.adminMode && !widget.supportMode) ...<Widget>[
                    Row(
                      children: <Widget>[
                        _Avatar(path: profile?.avatarPath, remote: remote),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                profile?.fullName ?? '—',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              SecondaryButton(
                                label: _uploading ? 'بنرفع…' : 'تغيير الصورة الشخصية',
                                icon: Icons.photo_camera_outlined,
                                onPressed: (_uploading || profile == null)
                                    ? null
                                    : () => _changePhoto(profile),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                  ],
                  InfoRow(label: 'الاسم', value: profile?.fullName ?? '—'),
                  InfoRow(label: 'الإيميل', value: remote.session?.user.email ?? '—'),
                  InfoRow(label: 'التليفون', value: profile?.phone ?? '—'),
                  if (!widget.adminMode && !widget.supportMode) InfoRow(label: 'المحافظة', value: profile?.governorate ?? '—'),
                  InfoRow(
                    label: 'الحالة',
                    value: profile == null
                        ? '—'
                        : profile.isApproved
                            ? 'معتمد'
                            : profile.status == 'rejected'
                                ? 'مرفوض'
                                : 'منتظر موافقة المشرف',
                  ),
                ],
              ),
            );
          },
        ),
        if (!widget.adminMode && !widget.supportMode) ...<Widget>[
          const SizedBox(height: 16),
          FutureBuilder<Map<String, List<num>>>(
            future: remote.nurseRatingStats(),
            builder: (BuildContext context, AsyncSnapshot<Map<String, List<num>>> snapshot) {
              final String me = remote.currentUserId ?? '';
              final List<num>? stat = snapshot.data?[me];
              final num avg = stat == null ? 0 : stat[0];
              final num count = stat == null ? 0 : stat[1];
              return AppCard(
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.star_rounded, color: AppColors.gold, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            count == 0 ? 'لسه مفيش تقييمات' : '$avg من ٥',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            count == 0
                                ? 'أول ما مريض يقيّم زيارة، متوسطك هيظهر هنا.'
                                : 'من $count تقييم',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        if (widget.adminMode) ...<Widget>[
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'معاينة',
            icon: Icons.visibility_outlined,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (BuildContext context) => const PreviewScreen()),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'تعديل بياناتي',
          icon: Icons.edit_outlined,
          onPressed: () async {
            final StaffProfile? profile = await remote.currentProfile();
            if (profile != null && context.mounted) {
              await _editProfile(profile);
            }
          },
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'تغيير كلمة السر',
          icon: Icons.lock_outline_rounded,
          onPressed: _changePassword,
        ),
        if (!widget.adminMode && !widget.supportMode) ...<Widget>[
          const SizedBox(height: 16),
          FutureBuilder<Map<String, dynamic>?>(
            future: remote.myEarnings(),
            builder: (BuildContext context, AsyncSnapshot<Map<String, dynamic>?> snapshot) {
              final Map<String, dynamic>? e = snapshot.data;
              final double total = ((e?['total'] as num?) ?? 0).toDouble();
              final double paid = ((e?['paid'] as num?) ?? 0).toDouble();
              final double due = ((e?['due'] as num?) ?? 0).toDouble();
              final List<dynamic> visits = (e?['visits'] as List<dynamic>?) ?? <dynamic>[];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(Icons.account_balance_wallet_outlined,
                            color: AppColors.goldDark, size: 20),
                        const SizedBox(width: 8),
                        Text('مستحقاتي', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 10),
                    InfoRow(label: 'إجمالي مستحقاتي', value: money(total)),
                    InfoRow(label: 'اللي اتدفعلي', value: money(paid)),
                    InfoRow(label: 'اللي لسه', value: money(due)),
                    if (visits.isNotEmpty) ...<Widget>[
                      const Divider(height: 20),
                      ...visits.take(10).map((dynamic v) {
                        final Map<String, dynamic> row = Map<String, dynamic>.from(v as Map);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '${row['service_type'] ?? ''} · ${row['governorate'] ?? ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              Text(
                                money(((row['nurse_share_amount'] as num?) ?? 0).toDouble()),
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.goldDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                row['paid_nurse_at'] == null ? 'لسه' : 'اتدفع',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 10.5,
                                  color: row['paid_nurse_at'] == null
                                      ? AppColors.amber
                                      : AppColors.green,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 16),
        SecondaryButton(
          label: 'خروج من الحساب',
          icon: Icons.logout_rounded,
          danger: true,
          onPressed: () => _signOut(context),
        ),
      ],
    );
  }
}

/// صورة الحساب الدائرية من المخزن الخاص بلينك موقّت.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.path, required this.remote});

  final String? path;
  final RemoteRequests remote;

  @override
  Widget build(BuildContext context) {
    final String? clean = (path == null || path!.isEmpty) ? null : path;
    return Container(
      width: 64,
      height: 64,
      decoration: const BoxDecoration(color: AppColors.goldSoft, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: clean == null
          ? const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 32)
          : FutureBuilder<String?>(
              future: remote.signedUrl(clean),
              builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
                final String? url = snapshot.data;
                if (url == null) {
                  return const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 32);
                }
                return Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                      const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 32),
                );
              },
            ),
    );
  }
}
