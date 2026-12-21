import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../utils/phone.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import 'code_screen.dart';
import '../../widgets/mint_background.dart';

/// تسجيل الدخول: الاسم + رقم الموبايل.
class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _name.text.trim();
    final String digits = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (name.length < 2) {
      setState(() => _error = 'اكتب اسمك الأول');
      return;
    }
    final String? phoneError = egyptianMobileError(_phone.text);
    if (phoneError != null) {
      setState(() => _error = phoneError);
      return;
    }
    final String normalized = normalizeEgyptianMobile(_phone.text) ?? digits;
    setState(() => _error = null);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => CodeScreen(
          role: widget.role,
          name: name,
          phone: normalized,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String roleTitle = widget.role == UserRole.nurse
        ? 'تسجيل ممرض'
        : widget.role == UserRole.admin
            ? 'دخول الإدارة'
            : 'تسجيل عميل';

    return MintScaffold(
      appBar: AppBar(title: Text(roleTitle)),
      body: ScreenBody(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Center(child: BrandMark(size: 62, showName: false)),
            const SizedBox(height: 22),
            Text('أهلاً بيك في تمريضي', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'اكتب اسمك ورقم موبايلك، وهنبعتلك كود تحقق.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 26),
            const _FieldLabel('اسمك'),
            TextField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'مثال: فهد محمد'),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('رقم الموبايل'),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                hintText: '01xxxxxxxxx',
                counterText: '',
                prefixIcon: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                  child: Text(
                    '+20',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.red),
              ),
            ],
            const SizedBox(height: 26),
            PrimaryButton(
              label: 'كمّل',
              icon: Icons.arrow_back_rounded,
              onPressed: _submit,
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'نسخة محلية للتجربة: مفيش رسالة SMS فعلية، وأي ٤ أرقام بتشتغل ككود.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.muted,
        ),
      ),
    );
  }
}
