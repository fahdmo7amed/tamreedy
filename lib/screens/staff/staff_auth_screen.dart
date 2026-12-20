import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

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
  bool _signUp = false;
  bool _busy = false;
  String? _error;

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
      if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty || _governorate == null) {
        setState(() => _error = 'اكتب اسمك وتليفونك واختار محافظتك.');
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signUp) {
        await remote.signUp(
          email: _email.text,
          password: _password.text,
          fullName: _name.text,
          phone: _phone.text,
          governorate: _governorate!,
        );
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
                ? 'تسجيل ممرض جديد'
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
                      ? 'سجل بياناتك، والمشرف هيراجع الحساب ويوافق عليه.'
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
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _governorate,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'المحافظة',
                        prefixIcon: Icon(Icons.place_outlined, size: 18),
                      ),
                      items: kGovernorates
                          .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                          .toList(growable: false),
                      onChanged: (String? value) => setState(() => _governorate = value),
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
                    label: _signUp ? 'سجل وابعت للمشرف' : 'دخول',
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
                  : () => setState(() {
                        _signUp = !_signUp;
                        _error = null;
                      }),
              child: Text(
                _signUp ? 'عندي حساب بالفعل — سجل دخول' : 'ممرض جديد؟ اعمل حساب',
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
