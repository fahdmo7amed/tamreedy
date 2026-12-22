import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';

/// شاشة تأكيد الإيميل.
///
/// الأساس إن المريض يفتح الرسالة ويضغط اللينك، واللينك بيرجع على التطبيق
/// ويدخّله على طول. ولو الرسالة فيها كود ٦ أرقام (لما نركّب SMTP خاص
/// والقوالب تبقى قابلة للتعديل) يقدر يكتبه من هنا برضه.
class EmailCodeScreen extends StatefulWidget {
  const EmailCodeScreen({
    super.key,
    required this.email,
    required this.onVerified,
    this.type = OtpType.signup,
    this.title = 'اكتب الكود اللي وصلك على الإيميل',
  });

  final String email;
  final OtpType type;
  final String title;
  final Future<void> Function() onVerified;

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final TextEditingController _code = TextEditingController();
  Timer? _timer;
  int _seconds = 60;
  bool _busy = false;
  bool _showCode = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_seconds <= 1) {
        t.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final String token = _code.text.trim();
    if (token.length < 6) {
      setState(() => _error = 'اكتب الكود ٦ أرقام.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bool ok = await AppScope.read(context)
          .remote
          .verifyEmailCode(email: widget.email, token: token, type: widget.type);
      if (!ok) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = 'مش قادرين نأكد الكود. جرب تاني.';
          });
        }
        return;
      }
      await widget.onVerified();
    } on BackendUnavailable catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    }
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final RemoteRequests remote = AppScope.read(context).remote;
      if (widget.type == OtpType.recovery) {
        await remote.requestPasswordReset(widget.email);
      } else {
        await remote.resendConfirmation(widget.email, type: widget.type);
      }
      if (mounted) {
        setState(() => _busy = false);
        _startTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('بعتنا رسالة جديدة. بص في الوارد والسبام.')),
        );
      }
    } on BackendUnavailable catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // شاشة الكود بتشتغل بس لما يكون فيه SMTP مظبط (المفتاح من لوحة التحكم).
    // من غير SMTP، Supabase بيبعت لينك، فبنوري التعليمات باللينك بدل خانة الكود.
    final bool codeMode = AppScope.read(context).settings['email_code'] == true;
    final bool showCodeField = codeMode && _showCode;
    return MintScaffold(
      appBar: AppBar(title: const Text('تأكيد الإيميل')),
      body: ScreenBody(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.mark_email_read_outlined, size: 52, color: AppColors.gold),
            const SizedBox(height: 14),
            Text(
              codeMode ? widget.title : 'فعّل إيميلك',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              codeMode
                  ? 'بعتنا كود ٦ أرقام على ${widget.email}. اكتبه تحت وكمّل.'
                  : 'بعتنا رسالة على ${widget.email}. افتحها واضغط على اللينك اللي فيها، '
                      'وهترجع للتطبيق وانت داخل على طول.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Text(
              codeMode
                  ? 'الكود بيخلص بعد شوية، وتقدر تطلب واحد جديد. مش لاقي الرسالة؟ بص في الـSpam.'
                  : 'مش لاقي الرسالة؟ بص في الـSpam الأول.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.red)),
            ],
            const SizedBox(height: 18),
            SecondaryButton(
              label: _seconds > 0 ? 'ابعت تاني بعد $_seconds ثانية' : 'ابعت الرسالة تاني',
              icon: Icons.refresh_rounded,
              onPressed: (_busy || _seconds > 0) ? null : _resend,
            ),
            const SizedBox(height: 10),
            if (!showCodeField && codeMode)
              TextButton(
                onPressed: _busy ? null : () => setState(() => _showCode = true),
                child: const Text(
                  'عندك كود ٦ أرقام؟ اكتبه من هنا',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else ...<Widget>[
              if (showCodeField) ...<Widget>[
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 26,
                  letterSpacing: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
                decoration: const InputDecoration(counterText: '', hintText: '——————'),
              ),
              const SizedBox(height: 6),
              Text(
                'أو افتح الرسالة واضغط على اللينك اللي فيها — هيرجعك للتطبيق وانت داخل.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'تأكيد الكود',
                loading: _busy,
                onPressed: _busy ? null : _verify,
              ),
              ],
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(true),
              child: const Text(
                'فعّلت الإيميل خلاص — سجّل دخول',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
