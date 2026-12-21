import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/version_label.dart';

/// شاشة إجبارية: الممرض يحدد نوعه قبل ما يشوف أي طلب.
/// من غيرها التوزيع بيعتمد على نوع مش موجود.
class NurseGenderGate extends StatefulWidget {
  const NurseGenderGate({super.key, required this.onSaved});

  final Future<void> Function() onSaved;

  @override
  State<NurseGenderGate> createState() => _NurseGenderGateState();
}

class _NurseGenderGateState extends State<NurseGenderGate> {
  String? _picked;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final String? gender = _picked;
    if (gender == null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final bool ok = await AppScope.read(context).remote.updateMyProfile(gender: gender);
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() {
        _saving = false;
        _error = 'مش قادرين نحفظ. جرب تاني.';
      });
      return;
    }
    await widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
          children: <Widget>[
            Text('حدد نوعك', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'بنوزّع الطلبات حسب نوع الممرض وتفضيل المريض، فلازم تحدد نوعك قبل ما تشوف الطلبات.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            for (final List<String> option in const <List<String>>[
              <String>['male', 'ممرض'],
              <String>['female', 'ممرضة'],
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _saving ? null : () => setState(() => _picked = option[0]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                    decoration: BoxDecoration(
                      color: _picked == option[0] ? const Color(0xFFFDF8EE) : AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _picked == option[0] ? AppColors.gold : AppColors.line,
                        width: _picked == option[0] ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          option[0] == 'female' ? Icons.female_rounded : Icons.male_rounded,
                          color: AppColors.goldDark,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            option[1],
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        Icon(
                          _picked == option[0]
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: _picked == option[0] ? AppColors.gold : AppColors.line,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(_error!, style: const TextStyle(fontFamily: 'Cairo', color: AppColors.red)),
            ],
            const SizedBox(height: 16),
            PrimaryButton(
              label: _saving ? 'بنحفظ…' : 'حفظ وكمّل',
              onPressed: _picked == null || _saving ? null : _save,
            ),
            const SizedBox(height: 24),
            const Center(child: VersionLabel(small: true)),
          ],
        ),
      ),
    );
  }
}
