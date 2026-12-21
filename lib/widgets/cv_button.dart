import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/remote_requests.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// «اعرض الـCV» للمشرف: لينك موقّت للملف في المخزن الخاص، أو «مفيش CV».
class CvButton extends StatefulWidget {
  const CvButton({super.key, required this.profile, this.compact = false});

  final StaffProfile profile;
  final bool compact;

  @override
  State<CvButton> createState() => _CvButtonState();
}

class _CvButtonState extends State<CvButton> {
  bool _busy = false;

  Future<void> _open() async {
    final String? path = widget.profile.cvPath;
    if (path == null || path.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final String? url = await AppScope.read(context).remote.signedUrl(path, seconds: 300);
      if (url == null) {
        messenger.showSnackBar(const SnackBar(content: Text('مش قادرين نفتح الـCV دلوقتي.')));
        return;
      }
      final bool opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened) {
        messenger.showSnackBar(const SnackBar(content: Text('مش قادرين نفتح الملف.')));
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('مش قادرين نفتح الملف.')));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.profile.hasCv) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.amberSoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'مفيش CV',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.amber),
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: _busy ? null : _open,
      icon: const Icon(Icons.description_outlined, size: 16),
      label: Text(_busy ? 'بنفتح…' : 'اعرض الـCV'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: AppColors.navy, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
