import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/remote_requests.dart';
import '../navigation.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'admin/admin_shell.dart';
import 'nurse/nurse_shell.dart';
import 'role_choice_screen.dart';
import 'staff/staff_gate_screen.dart';
import 'staff/nurse_gender_gate.dart';

/// شاشة البداية: الآية، وبعدها اختيار الدور.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _next() async {
    if (!mounted) {
      return;
    }
    final AppState state = AppScope.read(context);
    // جلسة السيرفر أولا: هي الحقيقة، والملف المحلي ممكن يكون قديم.
    if (state.remote.isSignedIn) {
      final StaffProfile? profile = await state.remote.currentProfile();
      if (!mounted) {
        return;
      }
      if (profile != null && profile.isAdmin) {
        _replace(const AdminShell());
        return;
      }
      if (profile != null && profile.isApproved) {
        if (profile.gender == null || profile.gender!.isEmpty) {
          _replace(NurseGenderGate(onSaved: () => state.loadSettings()));
          return;
        }
        _replace(const NurseShell());
        return;
      }
      if (profile != null) {
        // موقوف أو مستني موافقة: الشاشة بتاعت حالته.
        _replace(const StaffGateScreen());
        return;
      }
      // مفيش ملف طاقم: يبقى ده مريض داخل بحسابه.
      final AppUser? patient = state.user;
      if (patient != null) {
        openHome(context, patient.role);
        return;
      }
      await state.remote.signOut();
      _replace(const RoleChoiceScreen());
      return;
    }
    final AppUser? user = state.user;
    if (user != null) {
      openHome(context, user.role);
      return;
    }
    _replace(const RoleChoiceScreen());
  }

  void _replace(Widget screen) {
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (BuildContext context) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[AppColors.navyDeep, AppColors.navy, AppColors.navySoft],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Column(
              children: <Widget>[
                const Spacer(flex: 2),
                const _LogoBadge(),
                const SizedBox(height: 22),
                const Text(
                  'تمريضي',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'رعاية تمريضية في بيتك',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    color: AppColors.goldSoft,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                  decoration: BoxDecoration(
                    color: const Color(0x14FFFFFF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x33C8933A), width: 1.2),
                  ),
                  child: Column(
                    children: <Widget>[
                      const Icon(Icons.format_quote_rounded, color: AppColors.gold, size: 26),
                      const SizedBox(height: 6),
                      const Text(
                        'وَمَنْ أَحْيَاهَا فَكَأَنَّمَا أَحْيَا النَّاسَ جَمِيعًا',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 19,
                          height: 2,
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 46,
                        height: 1.4,
                        color: const Color(0x66C8933A),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'سورة المائدة - الآية ٣٢',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.goldSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.gold),
                  ),
                ),
                const SizedBox(height: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoBadge extends StatelessWidget {
  const _LogoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0x1AFFFFFF),
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.favorite_rounded, color: AppColors.gold, size: 44),
    );
  }
}
