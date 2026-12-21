import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../navigation.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../nurse/nurse_setup_screen.dart';
import '../../widgets/mint_background.dart';

/// كود التحقق (٤ أرقام).
class CodeScreen extends StatefulWidget {
  const CodeScreen({
    super.key,
    required this.role,
    required this.name,
    required this.phone,
  });

  final UserRole role;
  final String name;
  final String phone;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final TextEditingController _code = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.trim().length < 4) {
      setState(() => _error = 'الكود ٤ أرقام');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final AppState state = AppScope.read(context);
    try {
      await state.signIn(phone: widget.phone, role: widget.role, name: widget.name);
      if (!mounted) {
        return;
      }
      if (widget.role == UserRole.nurse && state.nurseProfile == null) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (BuildContext context) => const NurseSetupScreen()),
        );
        return;
      }
      await openHome(context, widget.role);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'حصلت مشكلة في التسجيل، جرّب تاني';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
      appBar: AppBar(title: const Text('كود التحقق')),
      body: ScreenBody(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('اكتب الكود', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'بعتناه على ${widget.phone}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 26),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 4,
              autofocus: true,
              textAlign: TextAlign.center,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: 14,
                color: AppColors.navy,
              ),
              decoration: const InputDecoration(hintText: '----', counterText: ''),
              onChanged: (String value) {
                if (value.length == 4) {
                  _submit();
                }
              },
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.red),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'دخول',
              loading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                'للتوضيح: في النسخة المحلية أي ٤ أرقام بتشتغل.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
