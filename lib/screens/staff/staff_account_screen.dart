import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../role_choice_screen.dart';

/// «حسابي» للطاقم: بيانات الحساب اللي جاية من السيرفر + خروج.
class StaffAccountScreen extends StatelessWidget {
  const StaffAccountScreen({super.key, this.adminMode = false});

  final bool adminMode;

  /// خروج: تأكيد، وبعدها مسح الجلسة والرجوع لاختيار الدور.
  Future<void> _signOut(BuildContext context) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('متأكد إنك عايز تخرج؟'),
        content: const Text('هتحتاج تسجل دخول تاني في المرة الجاية.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('أيوه، اخرج'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) {
      return;
    }
    final AppState state = AppScope.read(context);
    await state.remote.signOut();
    await state.signOut();
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (BuildContext context) => const RoleChoiceScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final RemoteRequests remote = state.remote;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        Text('حسابي', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          adminMode ? 'حساب المشرف' : 'حساب الممرض',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        FutureBuilder<StaffProfile?>(
          future: remote.currentProfile(),
          builder: (BuildContext context, AsyncSnapshot<StaffProfile?> snapshot) {
            final StaffProfile? profile = snapshot.data;
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  InfoRow(label: 'الاسم', value: profile?.fullName ?? '—'),
                  InfoRow(label: 'الإيميل', value: remote.session?.user.email ?? '—'),
                  InfoRow(label: 'التليفون', value: profile?.phone ?? '—'),
                  if (!adminMode) InfoRow(label: 'المحافظة', value: profile?.governorate ?? '—'),
                  InfoRow(
                    label: 'الحالة',
                    value: profile == null
                        ? '—'
                        : profile.isApproved
                            ? 'معتمد'
                            : profile.status == 'rejected'
                                ? 'مرفوض'
                                : 'منتظر موافقة المشرف',
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        SecondaryButton(
          label: 'خروج من الحساب',
          icon: Icons.logout_rounded,
          danger: true,
          onPressed: () => _signOut(context),
        ),
      ],
    );
  }
}
