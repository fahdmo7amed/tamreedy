import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/cv_button.dart';

/// «خدمة العملاء» عند المشرف: إنشاء حساب، إيقاف، حذف، وباسورد جديد.
class SupportTeamScreen extends StatefulWidget {
  const SupportTeamScreen({super.key});

  @override
  State<SupportTeamScreen> createState() => _SupportTeamScreenState();
}

class _SupportTeamScreenState extends State<SupportTeamScreen> {
  bool _loading = true;
  String? _error;
  List<StaffProfile> _staff = <StaffProfile>[];
  String? _busyId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<StaffProfile> list =
          await AppScope.read(context).remote.nurses(role: 'support');
      if (!mounted) {
        return;
      }
      setState(() {
        _staff = list;
        _loading = false;
      });
    } on BackendUnavailable catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  String _randomPassword() {
    const String pool = 'abcdefghjkmnpqrstuvwxyz23456789';
    final Random rnd = Random.secure();
    return List<String>.generate(8, (_) => pool[rnd.nextInt(pool.length)]).join();
  }

  Future<bool> _confirm(String title, String message) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('لا')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('أيوه')),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _add() async {
    final TextEditingController name = TextEditingController();
    final TextEditingController phone = TextEditingController();
    final TextEditingController email = TextEditingController();
    final TextEditingController password = TextEditingController(text: _randomPassword());
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('أضف خدمة عملاء'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'الحساب بيتعمل جاهز. بتشوف الطلبات وبتكلم المريض والممرض، '
                'ومش بتشوف حسابات ولا أسعار ولا تقييمات.',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, height: 1.6),
              ),
              const SizedBox(height: 8),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'التليفون'),
              ),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'الإيميل'),
              ),
              TextField(
                controller: password,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'الباسورد'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('إنشاء')),
        ],
      ),
    );
    if (go != true) {
      return;
    }
    if (name.text.trim().isEmpty || phone.text.trim().isEmpty || email.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('الاسم والتليفون والإيميل مطلوبين.')));
      return;
    }
    if (password.text.trim().length < 6) {
      messenger.showSnackBar(const SnackBar(content: Text('الباسورد ٦ حروف على الأقل.')));
      return;
    }
    final Map<String, dynamic> res = await remote.adminCreateSupport(
      email: email.text.trim(),
      password: password.text.trim(),
      fullName: name.text.trim(),
      phone: phone.text.trim(),
    );
    if (res['ok'] == true) {
      messenger.showSnackBar(SnackBar(
        content: Text('اتعمل حساب ${name.text.trim()} — الباسورد: ${password.text.trim()}'),
      ));
      await _load();
      return;
    }
    final String code = (res['code'] ?? '').toString();
    final String message = code == 'email_exists'
        ? 'الإيميل ده متسجل قبل كده — استخدم إيميل تاني.'
        : code == 'weak_password'
            ? 'الباسورد قصير، خليه ٦ حروف على الأقل.'
            : code == 'missing_fields'
                ? 'في بيانات ناقصة.'
                : code == 'not_admin'
                    ? 'الحساب ده مش حساب مشرف.'
                    : 'مش قادرين نعمل الحساب دلوقتي. جرب تاني.';
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _setStatus(StaffProfile person, String status) async {
    if (status == 'suspended') {
      final bool ok = await _confirm(
        'توقف حساب ${person.fullName}؟',
        'الحساب هيتقفل ومش هيشوف طلبات. تقدر ترجّعه من نفس الشاشة في أي وقت.',
      );
      if (!ok) {
        return;
      }
    }
    setState(() => _busyId = person.userId);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.read(context).remote.setNurseStatus(person.userId, status);
      messenger.showSnackBar(SnackBar(
        content: Text(status == 'suspended'
            ? 'تم إيقاف ${person.fullName}'
            : 'تم قبول ${person.fullName}'),
      ));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Future<void> _delete(StaffProfile person) async {
    if (!await _confirm(
      'حذف نهائي: ${person.fullName}؟',
      'ده مش إيقاف. الحساب بيتشال خالص ومش هيرجع. لو عايز توقفه مؤقتًا استخدم «إيقاف».',
    )) {
      return;
    }
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final bool ok = await remote.deleteNurse(person.userId);
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'اتمسح' : 'مش قادرين نمسحه')));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _resetPassword(StaffProfile person) async {
    final TextEditingController password = TextEditingController(text: _randomPassword());
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('باسورد جديد لـ ${person.fullName}'),
        content: TextField(
          controller: password,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'الباسورد الجديد'),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('حفظ')),
        ],
      ),
    );
    if (go != true) {
      return;
    }
    if (password.text.trim().length < 6) {
      messenger.showSnackBar(const SnackBar(content: Text('الباسورد ٦ حروف على الأقل.')));
      return;
    }
    final Map<String, dynamic> res =
        await remote.adminResetNursePassword(person.userId, password.text.trim());
    messenger.showSnackBar(SnackBar(
      content: Text(res['ok'] == true
          ? 'الباسورد اتغير. الباسورد الجديد: ${password.text.trim()}'
          : 'مش قادرين نغير الباسورد دلوقتي. جرب تاني.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('مش قادرين نجيب خدمة العملاء', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(_error!, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                SecondaryButton(label: 'حاول تاني', onPressed: _load),
              ],
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: <Widget>[
          PrimaryButton(
            label: 'أضف خدمة عملاء',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: _add,
          ),
          const SizedBox(height: 12),
          SectionTitle(title: 'الفريق (${_staff.length})'),
          if (_staff.isEmpty)
            const EmptyState(
              icon: Icons.headset_mic_outlined,
              title: 'مفيش خدمة عملاء',
              message: 'أضف حساب واديه للإيميل والباسورد اللي هتكلمه.',
            )
          else
            ..._staff.map((StaffProfile person) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                person.fullName.isEmpty ? person.email : person.fullName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            _StatusPill(status: person.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        InfoRow(label: 'التليفون', value: person.phone),
                        InfoRow(label: 'الإيميل', value: person.email),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            CvButton(profile: person),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            if (person.isApproved)
                              Expanded(
                                child: SecondaryButton(
                                  label: 'إيقاف',
                                  icon: Icons.pause_rounded,
                                  onPressed: _busyId == person.userId
                                      ? null
                                      : () => _setStatus(person, 'suspended'),
                                ),
                              )
                            else
                              Expanded(
                                child: SecondaryButton(
                                  label: 'قبول',
                                  icon: Icons.play_arrow_rounded,
                                  onPressed: _busyId == person.userId
                                      ? null
                                      : () => _setStatus(person, 'approved'),
                                ),
                              ),
                            if (!person.isApproved && person.status != 'rejected') ...<Widget>[
                              const SizedBox(width: 8),
                              Expanded(
                                child: SecondaryButton(
                                  label: 'رفض',
                                  icon: Icons.block_rounded,
                                  onPressed: _busyId == person.userId
                                      ? null
                                      : () => _setStatus(person, 'rejected'),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Expanded(
                              child: SecondaryButton(
                                label: 'باسورد',
                                icon: Icons.lock_reset_rounded,
                                onPressed: () => _resetPassword(person),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SecondaryButton(
                          label: 'حذف',
                          icon: Icons.delete_outline_rounded,
                          danger: true,
                          onPressed: () => _delete(person),
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final bool ok = status == 'approved';
    final String label = ok
        ? 'شغال'
        : status == 'suspended'
            ? 'موقوف'
            : status == 'rejected'
                ? 'مرفوض'
                : 'منتظر';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ok ? AppColors.greenSoft : AppColors.amberSoft,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: ok ? AppColors.green : AppColors.amber,
        ),
      ),
    );
  }
}
