import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

/// «حسابي» للطاقم: بيانات الحساب اللي جاية من السيرفر + خروج.
class StaffAccountScreen extends StatelessWidget {
  const StaffAccountScreen({super.key, this.adminMode = false});

  final bool adminMode;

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
          onPressed: () async {
            await remote.signOut();
            if (context.mounted) {
              Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
            }
          },
        ),
      ],
    );
  }
}
