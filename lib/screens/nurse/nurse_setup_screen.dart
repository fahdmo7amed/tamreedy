import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../navigation.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';
import '../../widgets/mint_background.dart';

/// أول مرة للممرض: بياناته المهنية، وبعدها حسابه يستنى التوثيق.
class NurseSetupScreen extends StatefulWidget {
  const NurseSetupScreen({super.key});

  @override
  State<NurseSetupScreen> createState() => _NurseSetupScreenState();
}

class _NurseSetupScreenState extends State<NurseSetupScreen> {
  final TextEditingController _name = TextEditingController();
  String? _governorate;
  String? _specialty;
  int _years = 3;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.text = AppScope.read(context).user?.name ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 2) {
      _snack('اكتب اسمك');
      return;
    }
    if (_governorate == null) {
      _snack('اختار المحافظة');
      return;
    }
    if (_specialty == null) {
      _snack('اختار التخصص');
      return;
    }
    setState(() => _saving = true);
    await AppScope.read(context).saveNurseProfile(
          name: _name.text.trim(),
          governorate: _governorate!,
          specialty: _specialty!,
          years: _years,
        );
    if (!mounted) {
      return;
    }
    await openHome(context, UserRole.nurse);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
        quiet: true,
      appBar: AppBar(title: const Text('بياناتك كممرض')),
      body: ScreenBody(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('عرّفنا بنفسك', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'البيانات دي اللي فريق التوثيق هيراجعها قبل ما تظهر للعملاء.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _name,
              decoration: const InputDecoration(hintText: 'الاسم بالكامل'),
            ),
            const SizedBox(height: 14),
            PickerField(
              label: 'المحافظة',
              value: _governorate,
              icon: Icons.place_outlined,
              onTap: () async {
                final String? picked = await showOptionSheet(
                  context,
                  title: 'المحافظة',
                  options: kGovernorates,
                  selected: _governorate,
                );
                if (picked != null) {
                  setState(() => _governorate = picked);
                }
              },
            ),
            const SizedBox(height: 14),
            PickerField(
              label: 'التخصص',
              value: _specialty,
              icon: Icons.medical_services_outlined,
              onTap: () async {
                final String? picked = await showOptionSheet(
                  context,
                  title: 'التخصص',
                  options: kSpecialties,
                  selected: _specialty,
                );
                if (picked != null) {
                  setState(() => _specialty = picked);
                }
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                const Text(
                  'سنين الخبرة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => setState(() => _years = (_years - 1).clamp(0, 40)),
                  icon: const Icon(Icons.remove_circle_outline, color: AppColors.navy),
                ),
                Text(
                  '$_years',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _years = (_years + 1).clamp(0, 40)),
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.navy),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x33B07B1E)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.verified_user_outlined, size: 18, color: AppColors.amber),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'حسابك هيبقى «مستني مراجعة» لحد ما الإدارة توثّقه. في النسخة التجريبية تقدر توثّقه من شاشة الإدارة.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.amber,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(label: 'احفظ وكمّل', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
