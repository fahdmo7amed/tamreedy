import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../theme/app_colors.dart';

/// «الإصدار 1.8.2» — بيتقرأ من ملف البناء نفسه، فمستحيل يختلف عن الـAPK.
class VersionLabel extends StatelessWidget {
  const VersionLabel({super.key, this.small = false, this.color});

  final bool small;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (BuildContext context, AsyncSnapshot<PackageInfo> snap) {
        if (!snap.hasData) {
          return const SizedBox.shrink();
        }
        final PackageInfo info = snap.data!;
        return Text(
          'الإصدار ${info.version} (${info.buildNumber})',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: small ? 10.5 : 12,
            color: color ?? AppColors.muted,
          ),
        );
      },
    );
  }
}
