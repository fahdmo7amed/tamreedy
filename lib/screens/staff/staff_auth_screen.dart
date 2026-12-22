import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../utils/phone.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../auth/email_code_screen.dart';

/// تسجيل دخول الطاقم (مشرف/ممرض) أو تسجيل ممرض جديد.
class StaffAuthScreen extends StatefulWidget {
  const StaffAuthScreen({super.key, required this.onSignedIn, this.adminOnly = false});

  final VoidCallback onSignedIn;

  /// باب المشرف: دخول بس، مفيش تسجيل حساب.
  final bool adminOnly;

  @override
  State<StaffAuthScreen> createState() => _StaffAuthScreenState();
}

class _StaffAuthScreenState extends State<StaffAuthScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  String? _governorate;
  String? _markaz;
  String _gender = 'male';
  bool _signUp = false;

  /// ممرض ولا متقدم لخدمة العملاء.
  String _role = 'nurse';
  bool _busy = false;
  String? _error;
  Uint8List? _idCardBytes;
  Uint8List? _nationalIdBytes;
  Uint8List? _avatarBytes;
  Uint8List? _cvBytes;
  String _cvExt = 'pdf';

  Future<void> _pickPhoto({String kind = 'id_card'}) async {
    try {
      final XFile? file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (file == null) {
        return;
      }
      final Uint8List bytes = await file.readAsBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        switch (kind) {
          case 'national_id':
            _nationalIdBytes = bytes;
            break;
          case 'avatar':
            _avatarBytes = bytes;
            break;
          default:
            _idCardBytes = bytes;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'مش قادرين نفتح الصور. جرب تاني.');
      }
    }
  }

  /// السيرة الذاتية: PDF أو صورة.
  Future<void> _pickCv() async {
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        dialogTitle: 'السيرة الذاتية (CV)',
        type: FileType.custom,
        allowedExtensions: const <String>['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (files.isEmpty) {
        return;
      }
      final PlatformFile file = files.first;
      final Uint8List bytes = await file.readAsBytes();
      final String ext = (file.extension ?? 'pdf').toLowerCase();
      if (mounted) {
        setState(() {
          _cvBytes = bytes;
          _cvExt = ext == 'jpeg' ? 'jpg' : ext;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'مش قادرين نفتح الملف. جرب تاني.');
      }
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final RemoteRequests remote = AppScope.read(context).remote;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'اكتب الإيميل وكلمة السر.');
      return;
    }
    if (_signUp) {
      if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
        setState(() => _error = 'اكتب اسمك وتليفونك.');
        return;
      }
      if (_role == 'nurse' && (_governorate == null || _markaz == null)) {
        setState(() => _error = 'اختار محافظتك ومركزك.');
        return;
      }
      final String? phoneError = egyptianMobileError(_phone.text);
      if (phoneError != null) {
        setState(() => _error = phoneError);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signUp) {
        final String phone = normalizeEgyptianMobile(_phone.text) ?? _phone.text.trim();
        await remote.signUpStaffAuth(
          email: _email.text,
          password: _password.text,
          fullName: _name.text,
        );
        if (!mounted) {
          return;
        }
        setState(() => _busy = false);
        // كود ٦ أرقام على الإيميل، وبعد التأكيد بيتكتب ملف الطاقم.
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext ctx) => EmailCodeScreen(
              email: _email.text.trim(),
              onVerified: () async {
                await remote.insertStaffProfile(
                  fullName: _name.text,
                  phone: phone,
                  role: _role,
                  governorate: _role == 'nurse' ? _governorate : null,
                  markaz: _role == 'nurse' ? _markaz : null,
                  gender: _role == 'nurse' ? _gender : null,
                );
                await _uploadDocs(remote);
                if (ctx.mounted) {
                  Navigator.of(ctx).popUntil((Route<dynamic> r) => r.isFirst);
                }
              },
            ),
          ),
        );
        if (mounted) {
          widget.onSignedIn();
        }
        return;
      } else {
        await remote.signIn(email: _email.text, password: _password.text);
      }
      if (!mounted) {
        return;
      }
      widget.onSignedIn();
    } on BackendUnavailable catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// صور التوثيق والـCV بعد تأكيد الإيميل. لو فشلت، الحساب بيفضل موجود.
  Future<void> _uploadDocs(RemoteRequests remote) async {
    final String? uid = remote.currentUserId;
    if (uid == null) {
      return;
    }
    if (_idCardBytes != null || _nationalIdBytes != null || _avatarBytes != null) {
      try {
        final String? idPath = _idCardBytes == null
            ? null
            : await remote.uploadNurseImage(userId: uid, kind: 'id_card', bytes: _idCardBytes!);
        final String? natPath = _nationalIdBytes == null
            ? null
            : await remote.uploadNurseImage(
                userId: uid, kind: 'national_id', bytes: _nationalIdBytes!);
        final String? avatarPath = _avatarBytes == null
            ? null
            : await remote.uploadNurseImage(userId: uid, kind: 'avatar', bytes: _avatarBytes!);
        await remote.setMyIds(
          idCardPath: idPath,
          nationalIdPath: natPath,
          avatarPath: avatarPath,
        );
      } on BackendUnavailable {
        // الحساب اتعمل بالفعل.
      }
    }
    if (_cvBytes != null) {
      try {
        final String path = await remote.uploadNurseImage(
          userId: uid,
          kind: 'cv',
          bytes: _cvBytes!,
          extension: _cvExt,
          contentType: _cvExt == 'pdf' ? 'application/pdf' : 'image/$_cvExt',
        );
        await remote.setMyIds(cvPath: path);
      } on BackendUnavailable {
        // الحساب اتعمل بالفعل.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        title: Text(widget.adminOnly
            ? 'دخول المشرف'
            : _signUp
                ? (_role == 'support' ? 'تقديم لخدمة العملاء' : 'تسجيل ممرض جديد')
                : 'دخول الممرضين'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          children: <Widget>[
            Text(
              widget.adminOnly
                  ? 'باب المشرف: دخول بحساب المشرف بس.'
                  : _signUp
                      ? (_role == 'support'
                          ? 'ارفع سيرتك الذاتية، والمشرف هيراجع طلبك ويوافق عليه.'
                          : 'سجل بياناتك، والمشرف هيراجع الحساب ويوافق عليه.')
                      : 'ممرض عندك حساب؟ سجل دخول. ممرض جديد؟ اعمل حساب وابعت للمشرف.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'الإيميل',
                      prefixIcon: Icon(Icons.alternate_email_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'كلمة السر',
                      prefixIcon: Icon(Icons.lock_outline_rounded, size: 18),
                    ),
                  ),
                  if (_signUp) ...<Widget>[
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _RolePill(
                            label: 'ممرض',
                            active: _role == 'nurse',
                            onTap: () => setState(() => _role = 'nurse'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RolePill(
                            label: 'خدمة العملاء',
                            active: _role == 'support',
                            onTap: () => setState(() => _role = 'support'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'الاسم بالكامل',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم التليفون',
                        prefixIcon: Icon(Icons.phone_outlined, size: 18),
                      ),
                    ),
                    if (_role == 'nurse') ...<Widget>[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _gender,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'النوع',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem<String>(value: 'male', child: Text('ممرض')),
                        DropdownMenuItem<String>(value: 'female', child: Text('ممرضة')),
                      ],
                      onChanged: (String? value) =>
                          setState(() => _gender = value ?? 'male'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _governorate,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'المحافظة',
                        prefixIcon: Icon(Icons.place_outlined, size: 18),
                      ),
                      items: kGovernorates
                          .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                          .toList(growable: false),
                      onChanged: (String? value) => setState(() {
                        _governorate = value;
                        _markaz = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _markaz,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'المركز / القسم',
                        prefixIcon: Icon(Icons.location_city_outlined, size: 18),
                      ),
                      items: (_governorate == null
                              ? const <String>[]
                              : (kMarkazByGovernorate[_governorate] ?? <String>[_governorate!]))
                          .map((String g) =>
                              DropdownMenuItem<String>(value: g, child: Text(g)))
                          .toList(growable: false),
                      onChanged: (String? value) => setState(() => _markaz = value),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'صور مطلوبة للموافقة: كارنيه التمريض وبطاقة الرقم القومي، وصورة شخصية عشان المشرف يعرفك. مفيش موافقة من غيرهم.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        height: 1.6,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _PhotoSlot(
                      label: 'كارنيه التمريض',
                      bytes: _idCardBytes,
                      onPick: _busy ? null : () => _pickPhoto(kind: 'id_card'),
                    ),
                    const SizedBox(height: 8),
                    _PhotoSlot(
                      label: 'بطاقة الرقم القومي',
                      bytes: _nationalIdBytes,
                      onPick: _busy ? null : () => _pickPhoto(kind: 'national_id'),
                    ),
                    const SizedBox(height: 8),
                    _PhotoSlot(
                      label: 'صورة شخصية',
                      bytes: _avatarBytes,
                      onPick: _busy ? null : () => _pickPhoto(kind: 'avatar'),
                    ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'السيرة الذاتية (CV) — موصى بها: ملف PDF أو صورة. المشرف بس اللي بيشوفها.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        height: 1.6,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _CvSlot(
                      bytes: _cvBytes,
                      extension: _cvExt,
                      onPick: _busy ? null : _pickCv,
                    ),
                  ],
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        const Icon(Icons.error_outline_rounded, color: AppColors.red, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: AppColors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: _signUp
                        ? (_role == 'support' ? 'ابعت طلبك للمشرف' : 'سجل وابعت للمشرف')
                        : 'دخول',
                    loading: _busy,
                    onPressed: _busy ? null : _submit,
                  ),
                ],
              ),
            ),
            if (!widget.adminOnly) ...<Widget>[
            const SizedBox(height: 10),
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      final bool signupOpen = AppScope.of(context).on('feature_nurse_signup');
                      if (!_signUp && !signupOpen) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('التسجيل مقفول مؤقتًا — كلم المشرف لو محتاج حساب جديد.')),
                        );
                        return;
                      }
                      setState(() {
                        _signUp = !_signUp;
                        _error = null;
                      });
                    },
              child: Text(
                _signUp ? 'عندي حساب بالفعل. سجل دخول' : 'ممرض جديد؟ اعمل حساب',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ],
          ],
        ),
      ),
    );
  }
}


/// خانة صورة واحدة: معاينة + زرار اختيار.
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({required this.label, required this.bytes, required this.onPick});

  final String label;
  final Uint8List? bytes;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 52,
              height: 52,
              child: bytes == null
                  ? const Icon(Icons.image_outlined, color: AppColors.muted)
                  : Image.memory(bytes!, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  bytes == null ? 'لسه ما اترفعتش' : 'جاهزة',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onPick,
            child: Text(
              bytes == null ? 'اختار صورة' : 'تغيير',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                color: AppColors.goldDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// زر اختيار: ممرض / خدمة العملاء.
class _RolePill extends StatelessWidget {
  const _RolePill({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.navy : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? AppColors.navy : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.white : AppColors.navy,
          ),
        ),
      ),
    );
  }
}

/// خانة السيرة الذاتية: PDF أو صورة.
class _CvSlot extends StatelessWidget {
  const _CvSlot({required this.bytes, required this.extension, required this.onPick});

  final Uint8List? bytes;
  final String extension;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(
              bytes == null ? Icons.attach_file_rounded : Icons.description_rounded,
              color: bytes == null ? AppColors.muted : AppColors.goldDark,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'السيرة الذاتية (CV)',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  bytes == null ? 'PDF أو صورة' : 'جاهزة (${extension.toUpperCase()})',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onPick,
            child: Text(
              bytes == null ? 'ارفع CV' : 'تغيير',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                color: AppColors.goldDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
