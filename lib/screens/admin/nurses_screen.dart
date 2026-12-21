import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/cv_button.dart';

/// «الممرضين» عند المشرف: اللي مستنيين موافقة + المعتمدين.
class NursesScreen extends StatefulWidget {
  const NursesScreen({super.key});

  @override
  State<NursesScreen> createState() => _NursesScreenState();
}

class _NursesScreenState extends State<NursesScreen> {
  bool _loading = true;
  String? _error;
  List<StaffProfile> _nurses = <StaffProfile>[];
  Map<String, List<num>> _stats = <String, List<num>>{};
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
      final RemoteRequests remote = AppScope.read(context).remote;
      final List<StaffProfile> list = await remote.nurses();
      final Map<String, List<num>> stats = await remote.nurseRatingStats();
      if (!mounted) {
        return;
      }
      setState(() {
        _nurses = list;
        _stats = stats;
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

  Future<void> _deleteNurse(StaffProfile nurse) async {
    if (!await _confirm(
      'حذف نهائي: ${nurse.fullName}؟',
      'ده مش إيقاف. الحذف بيشيل الملف خالص وبيقطع الوصول نهائي — '
          'مش هيرجع بالترجيع ومش هتلاقي بياناتها تاني. '
          'لو عايز توقفها مؤقتًا استخدم «إيقاف» بدل «حذف».',
    )) {
      return;
    }
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final bool ok = await remote.deleteNurse(nurse.userId);
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'اتمسح' : 'مش قادرين نمسحه')));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  String _randomPassword() {
    const String pool = 'abcdefghjkmnpqrstuvwxyz23456789';
    final Random rnd = Random.secure();
    return List<String>.generate(8, (_) => pool[rnd.nextInt(pool.length)]).join();
  }

  Future<void> _addNurse() async {
    final TextEditingController name = TextEditingController();
    final TextEditingController phone = TextEditingController();
    final TextEditingController email = TextEditingController();
    final TextEditingController password = TextEditingController(text: _randomPassword());
    String governorate = 'القاهرة';
    String? markaz;
    String gender = 'female';
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('أضف ممرض'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'الحساب بيتعمل معتمد على طول، وتقدر تضيف الصور بعدين من كارتّها.',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5),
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
                decoration: const InputDecoration(labelText: 'الإيميل'),
              ),
              TextField(
                controller: password,
                decoration: const InputDecoration(labelText: 'الباسورد (٦ حروف على الأقل)'),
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
              DropdownButtonFormField<String>(
                value: gender,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'النوع'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: 'female', child: Text('ممرضة')),
                  DropdownMenuItem<String>(value: 'male', child: Text('ممرض')),
                ],
                onChanged: (String? value) => gender = value ?? gender,
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('إنشاء الحساب')),
        ],
      ),
    );
    if (go != true) {
      return;
    }
    if (name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.trim().length < 6) {
      messenger.showSnackBar(
        const SnackBar(content: Text('الاسم والتليفون والإيميل مطلوبين، والباسورد ٦ حروف على الأقل.')),
      );
      return;
    }
    final Map<String, dynamic> res = await remote.adminCreateNurse(
      email: email.text.trim(),
      password: password.text.trim(),
      fullName: name.text.trim(),
      phone: phone.text.trim(),
      governorate: governorate,
      markaz: markaz,
      gender: gender,
    );
    if (res['ok'] == true) {
      messenger.showSnackBar(SnackBar(content: Text('اتعمل حساب ${name.text.trim()} — تقدر تدخل بيه على طول')));
      await _load();
      return;
    }
    final String code = (res['code'] ?? '').toString();
    final String message = code == 'email_exists'
        ? 'الإيميل ده متسجل قبل كده — استخدم إيميل تاني أو رجّع لها باسورد جديد من كارتّها.'
        : code == 'weak_password'
            ? 'الباسورد قصير، خليه ٦ حروف على الأقل.'
            : code == 'missing_fields'
                ? 'في بيانات ناقصة.'
                : 'مش قادرين نعمل الحساب دلوقتي. جرب تاني.';
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _resetPassword(StaffProfile nurse) async {
    final TextEditingController password = TextEditingController(text: _randomPassword());
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('باسورد جديد لـ ${nurse.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: password,
              decoration: const InputDecoration(labelText: 'الباسورد الجديد'),
            ),
            const SizedBox(height: 8),
            const Text(
              'بعد الحفظ قولها الباسورد ده، وهي تدخل بيه على طول.',
              style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5),
            ),
          ],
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
    final Map<String, dynamic> res = await remote.adminResetNursePassword(nurse.userId, password.text.trim());
    if (res['ok'] == true) {
      messenger.showSnackBar(SnackBar(content: Text('الباسورد اتغير. الباسورد الجديد: ${password.text.trim()}')));
      return;
    }
    messenger.showSnackBar(const SnackBar(content: Text('مش قادرين نغير الباسورد دلوقتي. جرب تاني.')));
  }

  Future<void> _editNurse(StaffProfile nurse) async {
    final TextEditingController name = TextEditingController(text: nurse.fullName);
    final TextEditingController phone = TextEditingController(text: nurse.phone);
    String governorate = nurse.governorate.isEmpty ? 'القاهرة' : nurse.governorate;
    String? markaz = nurse.markaz;
    String status = nurse.status;
    String gender = nurse.gender ?? 'male';
    final RemoteRequests remote = AppScope.read(context).remote;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('تعديل الممرض'),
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
              DropdownButtonFormField<String>(
                value: gender,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'النوع'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: 'male', child: Text('ممرض')),
                  DropdownMenuItem<String>(value: 'female', child: Text('ممرضة')),
                ],
                onChanged: (String? value) => gender = value ?? gender,
              ),
              DropdownButtonFormField<String>(
                value: status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الحالة'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: 'approved', child: Text('معتمد')),
                  DropdownMenuItem<String>(value: 'pending', child: Text('منتظر')),
                  DropdownMenuItem<String>(value: 'suspended', child: Text('موقوف')),
                  DropdownMenuItem<String>(value: 'rejected', child: Text('مرفوض')),
                ],
                onChanged: (String? value) => status = value ?? status,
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
      final bool ok = await remote.adminUpdateNurse(
        userId: nurse.userId,
        fullName: name.text.trim(),
        phone: phone.text.trim(),
        governorate: governorate,
        markaz: markaz,
        status: status,
        gender: gender,
      );
      messenger.showSnackBar(SnackBar(content: Text(ok ? 'اتحفظ' : 'مش قادرين نحفظ')));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _setStatus(StaffProfile nurse, String status) async {
    if (status == 'suspended') {
      final bool ok = await _confirm(
        'توقف حساب ${nurse.fullName}؟',
        'الحساب هيتقفل ومش هيشوف طلبات ومش هيقدر يستلم حاجة. '
            'الملف والصورة والتقييمات والسجل كله بيفضل زي ما هو، '
            'وتقدر ترجّعه تاني من قسم «موقوفين» في أي وقت.',
      );
      if (!ok) {
        return;
      }
    }
    setState(() => _busyId = nurse.userId);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.read(context).remote.setNurseStatus(nurse.userId, status);
      final String message = status == 'approved'
          ? 'تم قبول ${nurse.fullName}'
          : status == 'suspended'
              ? 'تم إيقاف ${nurse.fullName} — تقدر ترجّعه من قسم «موقوفين»'
              : 'تم رفض ${nurse.fullName}';
      messenger.showSnackBar(SnackBar(content: Text(message)));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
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
                Text('مش قادرين نجيب الممرضين', style: Theme.of(context).textTheme.titleMedium),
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

    final List<StaffProfile> pending =
        _nurses.where((StaffProfile n) => n.isPending).toList(growable: false);
    final List<StaffProfile> approved =
        _nurses.where((StaffProfile n) => n.isApproved).toList(growable: false);
    final List<StaffProfile> rejected =
        _nurses.where((StaffProfile n) => n.isRejected).toList(growable: false);
    final List<StaffProfile> suspended =
        _nurses.where((StaffProfile n) => n.isSuspended).toList(growable: false);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: <Widget>[
          PrimaryButton(
            label: 'أضف ممرض',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: _addNurse,
          ),
          const SizedBox(height: 12),
          SectionTitle(title: 'مستنيين موافقة (${pending.length})'),
          if (pending.isEmpty)
            const EmptyState(
              icon: Icons.hourglass_empty_rounded,
              title: 'مفيش طلبات انضمام',
              message: 'أول ما ممرض يعمل حساب، هيظهر هنا للموافقة.',
            )
          else
            ...pending.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: _busyId == nurse.userId,
                    stats: _stats[nurse.userId],
                    onApprove: () => _setStatus(nurse, 'approved'),
                    onReject: () => _setStatus(nurse, 'rejected'),
                    onSuspend: () => _setStatus(nurse, 'suspended'),
                    onDelete: () => _deleteNurse(nurse),
                    onEdit: () => _editNurse(nurse),
                    onPassword: () => _resetPassword(nurse),
                  ),
                )),
          const SizedBox(height: 8),
          SectionTitle(title: 'المعتمدين (${approved.length})'),
          if (approved.isEmpty)
            const EmptyState(
              icon: Icons.groups_outlined,
              title: 'مفيش ممرضين معتمدين',
              message: 'الممرض بيظهر هنا بعد ما توافق على حسابه.',
            )
          else
            ...approved.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: false,
                    stats: _stats[nurse.userId],
                    onSuspend: () => _setStatus(nurse, 'suspended'),
                    onDelete: () => _deleteNurse(nurse),
                    onEdit: () => _editNurse(nurse),
                    onPassword: () => _resetPassword(nurse),
                  ),
                )),
          if (suspended.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            SectionTitle(title: 'موقوفين (${suspended.length})'),
            ...suspended.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: _busyId == nurse.userId,
                    stats: _stats[nurse.userId],
                    onApprove: () => _setStatus(nurse, 'approved'),
                    onDelete: () => _deleteNurse(nurse),
                    onEdit: () => _editNurse(nurse),
                    onPassword: () => _resetPassword(nurse),
                  ),
                )),
          ],
          if (rejected.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            SectionTitle(title: 'مرفوضين (${rejected.length})'),
            ...rejected.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: _busyId == nurse.userId,
                    stats: _stats[nurse.userId],
                    onApprove: () => _setStatus(nurse, 'approved'),
                    onDelete: () => _deleteNurse(nurse),
                    onEdit: () => _editNurse(nurse),
                    onPassword: () => _resetPassword(nurse),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _NurseCard extends StatelessWidget {
  const _NurseCard({
    required this.nurse,
    required this.busy,
    this.stats,
    this.onApprove,
    this.onReject,
    this.onSuspend,
    this.onDelete,
    this.onEdit,
    this.onPassword,
  });

  final StaffProfile nurse;
  final bool busy;
  final List<num>? stats;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onSuspend;
  final VoidCallback? onDelete;
  final VoidCallback? onPassword;
  final VoidCallback? onEdit;

  Future<void> _showRatings(BuildContext context) async {
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.nurseRecentRatings(nurse.userId);
    if (!context.mounted) {
      return;
    }
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('تقييمات ${nurse.fullName.isEmpty ? nurse.email : nurse.fullName}'),
        content: SizedBox(
          width: double.maxFinite,
          child: rows.isEmpty
              ? const Text('مفيش تقييمات لسه.')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: rows.length,
                  separatorBuilder: (BuildContext context, int index) => const Divider(),
                  itemBuilder: (BuildContext context, int index) {
                    final Map<String, dynamic> row = rows[index];
                    final String note = (row['rating_note'] ?? '').toString();
                    return ListTile(
                      dense: true,
                      leading: Text(
                        '${row['rating']}★',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldDark,
                        ),
                      ),
                      title: Text(
                        '${row['service_type'] ?? ''} · ${row['governorate'] ?? ''}',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 12),
                      ),
                      subtitle: note.isEmpty
                          ? null
                          : Text(note, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5)),
                    );
                  },
                ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _NurseAvatar(nurse: nurse),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      nurse.fullName.isEmpty ? nurse.email : nurse.fullName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Row(
                      children: <Widget>[
                        const Icon(Icons.star_rounded, size: 15, color: AppColors.gold),
                        const SizedBox(width: 3),
                        Text(
                          (stats == null || (stats![1] as num) == 0)
                              ? 'لسه مفيش تقييم'
                              : '${stats![0]} من ٥ · ${stats![1]} تقييم',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                        if (stats != null && (stats![1] as num) > 0) ...<Widget>[
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => _showRatings(context),
                            child: const Text(
                              'اعرض التقييمات',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                color: AppColors.goldDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: nurse.isApproved
                      ? AppColors.greenSoft
                      : nurse.isRejected
                          ? AppColors.redSoft
                          : nurse.isSuspended
                              ? AppColors.redSoft
                              : AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  nurse.isApproved
                      ? 'معتمد'
                      : nurse.isRejected
                          ? 'مرفوض'
                          : nurse.isSuspended
                              ? 'موقوف'
                              : 'مستني',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: nurse.isApproved
                        ? AppColors.green
                        : (nurse.isRejected || nurse.isSuspended ? AppColors.red : AppColors.amber),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          InfoRow(label: 'النوع', value: nurse.genderLabel),
          InfoRow(label: 'المحافظة', value: nurse.governorate.isEmpty ? '—' : nurse.governorate),
          _NurseDocs(nurse: nurse),
          InfoRow(
            label: 'المكان',
            value: (nurse.markaz == null || nurse.markaz!.isEmpty)
                ? nurse.governorate
                : '${nurse.governorate} · ${nurse.markaz}',
          ),
          InfoRow(label: 'التليفون', value: nurse.phone.isEmpty ? '—' : nurse.phone),
          InfoRow(label: 'الإيميل', value: nurse.email),
          InfoRow(label: 'اتسجل', value: dayLabelLong(nurse.createdAt)),
          if (onApprove != null || onReject != null) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (onApprove != null)
                  Expanded(
                    child: PrimaryButton(
                      label: nurse.isSuspended ? 'إرجاع' : 'قبول',
                      loading: busy,
                      onPressed: busy ? null : onApprove,
                    ),
                  ),
                if (onApprove != null && onReject != null) const SizedBox(width: 10),
                if (onReject != null)
                  Expanded(
                    child: SecondaryButton(
                      label: 'رفض',
                      danger: true,
                      onPressed: busy ? null : onReject,
                    ),
                  ),
              ],
            ),
          ],
          if (onPassword != null) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SecondaryButton(
                label: 'باسورد جديد',
                icon: Icons.password_rounded,
                onPressed: onPassword,
              ),
            ),
          ],
          if (onEdit != null || onSuspend != null || onDelete != null) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (onEdit != null)
                  Expanded(
                    child: SecondaryButton(
                      label: 'تعديل',
                      icon: Icons.edit_outlined,
                      onPressed: onEdit,
                    ),
                  ),
                if (onEdit != null) const SizedBox(width: 8),
                if (onSuspend != null)
                  Expanded(
                    child: SecondaryButton(
                      label: 'إيقاف',
                      icon: Icons.pause_circle_outline_rounded,
                      onPressed: onSuspend,
                    ),
                  ),
                if (onSuspend != null) const SizedBox(width: 8),
                if (onDelete != null)
                  Expanded(
                    child: SecondaryButton(
                      label: 'حذف',
                      icon: Icons.delete_outline_rounded,
                      danger: true,
                      onPressed: onDelete,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}


/// صور الكارنيه والبطاقة للممرض: بتتجاب بلينك موقّت عند الطلب.
class _NurseDocs extends StatelessWidget {
  const _NurseDocs({required this.nurse});

  final StaffProfile nurse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
        children: <Widget>[
          Expanded(
            child: _DocTile(
              label: 'كارنيه التمريض',
              path: nurse.idCardPath,
              missingLabel: 'مفيش كارنيه',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _DocTile(
              label: 'بطاقة الرقم القومي',
              path: nurse.nationalIdPath,
              missingLabel: 'مفيش بطاقة',
            ),
          ),
        ],
          ),
          const SizedBox(height: 8),
          CvButton(profile: nurse),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({required this.label, required this.path, required this.missingLabel});

  final String label;
  final String? path;
  final String missingLabel;

  @override
  Widget build(BuildContext context) {
    final String? clean = (path == null || path!.isEmpty) ? null : path;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 4),
        if (clean == null)
          Container(
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              missingLabel,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.amber),
            ),
          )
        else
          FutureBuilder<String?>(
            future: AppScope.read(context).remote.signedUrl(clean),
            builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
              final String? url = snapshot.data;
              if (url == null) {
                return Container(
                  height: 84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: snapshot.connectionState == ConnectionState.waiting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'مش قادرين نفتح الصورة',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 10, color: AppColors.muted),
                        ),
                );
              }
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  url,
                  height: 84,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) => Container(
                    height: 84,
                    alignment: Alignment.center,
                    color: AppColors.cream,
                    child: const Text(
                      'الصورة مش ظاهرة',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 10, color: AppColors.muted),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}


/// صورة الممرض الدائرية في قايمة المشرف.
class _NurseAvatar extends StatelessWidget {
  const _NurseAvatar({required this.nurse});

  final StaffProfile nurse;

  @override
  Widget build(BuildContext context) {
    final String? clean =
        (nurse.avatarPath == null || nurse.avatarPath!.isEmpty) ? null : nurse.avatarPath;
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(color: AppColors.goldSoft, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: clean == null
          ? const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 22)
          : FutureBuilder<String?>(
              future: AppScope.read(context).remote.signedUrl(clean),
              builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
                final String? url = snapshot.data;
                if (url == null) {
                  return const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 22);
                }
                return Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                      const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 22),
                );
              },
            ),
    );
  }
}
