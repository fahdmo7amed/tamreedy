import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../navigation.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/phone.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';
import 'email_code_screen.dart';

/// حساب المريض: دخول أو حساب جديد بإيميل وباسورد.
class PatientAuthScreen extends StatefulWidget {
  const PatientAuthScreen({super.key, this.startWithSignUp = false});

  final bool startWithSignUp;

  @override
  State<PatientAuthScreen> createState() => _PatientAuthScreenState();
}

class _PatientAuthScreenState extends State<PatientAuthScreen> {
  late bool _signUp = widget.startWithSignUp;
  bool _busy = false;
  String? _error;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  String? _governorate;
  String? _markaz;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppState state = AppScope.read(context);
    final String email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'اكتب إيميل صح.');
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = 'كلمة السر ٦ حروف على الأقل.');
      return;
    }
    if (_signUp) {
      if (_name.text.trim().length < 2) {
        setState(() => _error = 'اكتب اسمك.');
        return;
      }
      final String? phoneError = egyptianMobileError(_phone.text);
      if (phoneError != null) {
        setState(() => _error = phoneError);
        return;
      }
      if (_governorate == null || _markaz == null) {
        setState(() => _error = 'اختار محافظتك ومركزك.');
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
        final bool signedIn = await state.remote.signUpPatient(
          email: email,
          password: _password.text,
          fullName: _name.text.trim(),
          phone: phone,
          governorate: _governorate!,
          markaz: _markaz,
        );
        if (!signedIn) {
          if (!mounted) {
            return;
          }
          setState(() => _busy = false);
          final bool? done = await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (BuildContext ctx) => EmailCodeScreen(
                email: email,
                onVerified: () async {
                  await state.linkPatientAccount(
                    name: _name.text.trim(),
                    email: email,
                    phone: phone,
                  );
                  if (ctx.mounted) {
                    await openHome(ctx, UserRole.client);
                  }
                },
              ),
            ),
          );
          // رجع وقال «فعّلت الإيميل» — بنوديه على تسجيل الدخول.
          if (done == true && mounted) {
            setState(() {
              _signUp = false;
              _error = null;
            });
          }
          return;
        }
        await state.linkPatientAccount(
          name: _name.text.trim(),
          email: email,
          phone: phone,
        );
      } else {
        await state.remote.signInPatient(email: email, password: _password.text);
        final String name = (state.remote.session?.user.userMetadata?['full_name'] ?? '').toString();
        await state.linkPatientAccount(name: name, email: email, phone: '');
      }
      if (!mounted) {
        return;
      }
      await openHome(context, UserRole.client);
    } on BackendUnavailable catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'حصلت مشكلة. جرب تاني.';
        });
      }
    }
  }

  /// نسيت الباسورد: كود على الإيميل، وبعدها باسورد جديد.
  Future<void> _forgotPassword() async {
    final String email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'اكتب إيميلك الأول فوق.');
      return;
    }
    final AppState state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.remote.requestPasswordReset(email);
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext ctx) => EmailCodeScreen(
            email: email,
            type: OtpType.recovery,
            title: 'استعادة كلمة السر',
            onVerified: () async {
              final TextEditingController fresh = TextEditingController();
              final bool? save = await showDialog<bool>(
                context: ctx,
                builder: (BuildContext c) => AlertDialog(
                  title: const Text('كلمة السر الجديدة'),
                  content: TextField(
                    controller: fresh,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'كلمة السر الجديدة'),
                  ),
                  actions: <Widget>[
                    TextButton(
                        onPressed: () => Navigator.of(c).pop(false), child: const Text('إلغاء')),
                    TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('حفظ')),
                  ],
                ),
              );
              if (save != true || fresh.text.trim().length < 6) {
                return;
              }
              await state.remote.updatePassword(fresh.text.trim());
              final String name =
                  (state.remote.session?.user.userMetadata?['full_name'] ?? '').toString();
              await state.linkPatientAccount(name: name, email: email, phone: '');
              if (ctx.mounted) {
                await openHome(ctx, UserRole.client);
              }
            },
          ),
        ),
      );
    } on BackendUnavailable catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
      appBar: AppBar(title: Text(_signUp ? 'حساب جديد' : 'دخول المرضى')),
      body: ScreenBody(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Center(child: BrandMark(size: 58, showName: false)),
            const SizedBox(height: 18),
            Text(
              _signUp ? 'اعمل حسابك في دقيقة' : 'أهلاً بيك تاني',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              _signUp
                  ? 'بالإيميل والباسورد، وطلباتك تفضل معاك على أي موبايل.'
                  : 'ادخل بإيميلك وكلمة السر.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            if (_signUp) ...<Widget>[
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'الاسم بالكامل'),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'الإيميل'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'كلمة السر'),
            ),
            if (_signUp) ...<Widget>[
              const SizedBox(height: 12),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم الموبايل (للتواصل)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _governorate,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المحافظة'),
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
                decoration: const InputDecoration(labelText: 'المركز / القسم'),
                items: (_governorate == null
                        ? const <String>[]
                        : (kMarkazByGovernorate[_governorate] ?? <String>[_governorate!]))
                    .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                    .toList(growable: false),
                onChanged: (String? value) => setState(() => _markaz = value),
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.red)),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: _signUp ? 'اعمل الحساب' : 'دخول',
              loading: _busy,
              onPressed: _busy ? null : _submit,
            ),
            if (!_signUp) ...<Widget>[
              TextButton(
                onPressed: _busy ? null : _forgotPassword,
                child: const Text(
                  'نسيت الباسورد؟',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _signUp = !_signUp;
                        _error = null;
                      }),
              child: Text(
                _signUp ? 'عندي حساب بالفعل. دخول' : 'معنديش حساب؟ اعمل حساب',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
