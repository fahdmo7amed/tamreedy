import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../admin/admin_shell.dart';
import '../nurse/nurse_shell.dart';
import '../support/support_shell.dart';
import 'dues_suspended_screen.dart';
import 'pending_approval_screen.dart';
import 'staff_auth_screen.dart';
import 'nurse_gender_gate.dart';

/// بواب الطاقم: بيقرر يعرض تسجيل الدخول، ولا شاشة انتظار الموافقة،
/// ولا شاشة المشرف، ولا شاشة الممرض.
class StaffGateScreen extends StatefulWidget {
  const StaffGateScreen({super.key, this.adminOnly = false});

  /// لو true: باب المشرف بس. أي حساب تاني بيخرج برسالة واضحة.
  final bool adminOnly;

  @override
  State<StaffGateScreen> createState() => _StaffGateScreenState();
}

class _StaffGateScreenState extends State<StaffGateScreen> {
  bool _loading = true;
  String? _error;
  StaffProfile? _profile;
  Map<String, dynamic>? _dues;
  bool _bridging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final AppState state = AppScope.read(context);
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final StaffProfile? profile = await state.remote.currentProfile();
      if (!mounted) {
        return;
      }
      if (profile != null) {
        if (widget.adminOnly && !profile.isAdmin) {
          await state.remote.signOut();
          if (!mounted) {
            return;
          }
          setState(() {
            _profile = null;
            _loading = false;
            _error = 'الحساب ده مش حساب مشرف. ادخل من باب الممرضين.';
          });
          return;
        }
        if (!widget.adminOnly && profile.isAdmin) {
          await state.remote.signOut();
          if (!mounted) {
            return;
          }
          setState(() {
            _profile = null;
            _loading = false;
            _error = 'ده حساب مشرف. ادخل من باب المشرف.';
          });
          return;
        }
        // خدمة العملاء: بابهم هو باب الطاقم، وشاشتهم الطلبات بس.
        if (profile.isSupport && widget.adminOnly) {
          await state.remote.signOut();
          if (!mounted) {
            return;
          }
          setState(() {
            _profile = null;
            _loading = false;
            _error = 'الحساب ده حساب خدمة عملاء، مش حساب مشرف.';
          });
          return;
        }
        if (profile.isSupport) {
          setState(() {
            _profile = profile;
            _loading = false;
          });
          return;
        }
        // الممرضة: فحص المستحقات المتأخرة (بيوقّف/بيرجّع الحساب من السيرفر).
        if (profile.role == 'nurse') {
          final Map<String, dynamic>? dues = await state.remote.nurseDues();
          if (dues != null && (dues['status'] ?? '') == 'suspended') {
            final StaffProfile? fresh = await state.remote.currentProfile();
            if (!mounted) {
              return;
            }
            setState(() {
              _dues = dues;
              _profile = fresh ?? profile;
              _loading = false;
            });
            return;
          }
        }
      }
      // حساب من غير ملف طاقم (زي حساب جوجل): مفيش دخول لباب الطاقم.
      if (profile == null) {
        await state.remote.signOut();
        if (!mounted) {
          return;
        }
        setState(() {
          _profile = null;
          _loading = false;
          _error = 'الحساب ده مش حساب طاقم. لو إنت مريض، ادخل من باب المريض.';
        });
        return;
      }
      if (profile.isApproved && !profile.isAdmin && state.user == null) {
        // الممرض المعتمد بيكمل على شاشات التطبيق المحلية بنفس بياناته.
        setState(() => _bridging = true);
        await state.signIn(
          phone: profile.phone.isEmpty ? '01000000000' : profile.phone,
          role: UserRole.nurse,
          name: profile.fullName.isEmpty ? 'ممرض' : profile.fullName,
        );
        if (!mounted) {
          return;
        }
        setState(() => _bridging = false);
      }
      setState(() {
        _profile = profile;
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

  Future<void> _signOut() async {
    await AppScope.read(context).remote.signOut();
    if (mounted) {
      setState(() {
        _profile = null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final RemoteRequests remote = state.remote;

    if (!remote.isSignedIn) {
      return StaffAuthScreen(onSignedIn: _load, adminOnly: widget.adminOnly);
    }
    if (_loading || _bridging) {
      return const Scaffold(
        backgroundColor: AppColors.cream,
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: <Widget>[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('مش قادرين نحمّل حسابك', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(_error!, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    SecondaryButton(label: 'حاول تاني', onPressed: _load),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final StaffProfile? profile = _profile;
    if (profile == null) {
      return PendingApprovalScreen(profile: null, onSignOut: _signOut);
    }
    if (profile.isAdmin && widget.adminOnly) {
      return const AdminShell();
    }
    if (profile.isSupport && !widget.adminOnly) {
      if (profile.isApproved) {
        return const SupportShell();
      }
      return PendingApprovalScreen(profile: profile, onSignOut: _signOut);
    }
    // موقوفة بسبب مستحقات: شاشة واضحة بالمبلغ وتاريخ الاستحقاق.
    if (profile.role == 'nurse' &&
        _dues != null &&
        (profile.isSuspended || (_dues!['status'] ?? '') == 'suspended') &&
        (profile.suspendedReason == 'مستحقات متأخرة' ||
            (_dues!['suspended_reason'] ?? '') == 'مستحقات متأخرة')) {
      return DuesSuspendedScreen(dues: _dues!, onSignOut: _signOut, onRetry: _load);
    }
    if (profile.isApproved && !widget.adminOnly) {
      // ممرض نوعه فاضي: لازم يحدده قبل أي حاجة، ومفيش تخطي.
      if (profile.gender == null || profile.gender!.isEmpty) {
        return NurseGenderGate(onSaved: _load);
      }
      return const NurseShell();
    }
    return PendingApprovalScreen(profile: profile, onSignOut: _signOut);
  }
}
