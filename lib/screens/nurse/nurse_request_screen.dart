import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';

/// تفاصيل الطلب عند الممرض: قبول، طريق، كود وصول، إنهاء.
class NurseRequestScreen extends StatefulWidget {
  const NurseRequestScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<NurseRequestScreen> createState() => _NurseRequestScreenState();
}

class _NurseRequestScreenState extends State<NurseRequestScreen> {
  final TextEditingController _code = TextEditingController();
  Timer? _timer;
  bool _busy = false;
  String? _codeError;
  int _attempts = 5;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        AppScope.read(context).refresh();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  ServiceRequest? _find(AppState state) {
    for (final ServiceRequest request in <ServiceRequest>[
      ...state.nurseActiveRequests,
      ...state.pendingRequests,
    ]) {
      if (request.id == widget.requestId) {
        return request;
      }
    }
    return null;
  }

  Future<void> _accept(ServiceRequest request) async {
    setState(() => _busy = true);
    await AppScope.read(context).acceptRequest(request);
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم قبول الطلب — العميل شافك')),
      );
    }
  }

  Future<void> _onTheWay(ServiceRequest request) async {
    setState(() => _busy = true);
    await AppScope.read(context).markOnTheWay(request);
    if (mounted) {
      setState(() => _busy = false);
    }
  }

  Future<void> _confirmCode(ServiceRequest request) async {
    if (_code.text.trim().length < 4) {
      setState(() => _codeError = 'اكتب الـ٤ أرقام');
      return;
    }
    setState(() => _busy = true);
    final bool ok = await AppScope.read(context).confirmArrival(request, _code.text.trim());
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      if (!ok) {
        _attempts = (_attempts - 1).clamp(0, 5);
        _codeError = _attempts == 0
            ? 'الكود غلط ٥ مرات — كلّم الدعم'
            : 'الكود غلط. باقي $_attempts محاولات.';
        _code.clear();
      } else {
        _codeError = null;
      }
    });
  }

  Future<void> _finish(ServiceRequest request) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('خلّصت الزيارة؟', style: TextStyle(fontFamily: 'Cairo', fontSize: 17)),
        content: Text(
          'هيتضاف ${money(request.nurseShare)} على رصيدك.',
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('لسه', style: TextStyle(fontFamily: 'Cairo', color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('خلصت', style: TextStyle(fontFamily: 'Cairo', color: AppColors.green)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    await AppScope.read(context).finishVisit(request);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('الزيارة خلصت — اتضاف ${money(request.nurseShare)} لرصيدك')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ServiceRequest? request = _find(state);

    if (request == null) {
      return MintScaffold(
        quiet: true,
        appBar: AppBar(title: const Text('تفاصيل الطلب')),
        body: const Center(
          child: EmptyState(
            icon: Icons.inbox_outlined,
            title: 'الطلب مش موجود',
            message: 'ممكن يكون اتلغي أو خلص.',
          ),
        ),
      );
    }

    return MintScaffold(
        quiet: true,
      appBar: AppBar(title: const Text('تفاصيل الطلب')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          AppCard(
            color: AppColors.navy,
            borderColor: AppColors.navy,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        request.serviceName,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'سعر الزيارة ${money(request.price)} · نصيبك ${money(request.nurseShare)}',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.goldSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip(status: request.status),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('العميل', style: Theme.of(context).textTheme.titleMedium),
                const Divider(height: 20),
                InfoRow(label: 'الاسم', value: request.clientName, icon: Icons.person_outline_rounded),
                InfoRow(label: 'الموبايل', value: request.clientPhone, icon: Icons.phone_outlined),
                InfoRow(label: 'المحافظة', value: request.governorate, icon: Icons.place_outlined),
                InfoRow(label: 'العنوان', value: request.address, icon: Icons.home_outlined),
                InfoRow(
                  label: 'الميعاد',
                  value: '${relativeDayLabel(request.day)} · ${request.slot}',
                  icon: Icons.schedule_outlined,
                ),
                if (request.notes.isNotEmpty)
                  InfoRow(label: 'ملاحظات', value: request.notes, icon: Icons.sticky_note_2_outlined),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (request.status == RequestStatus.pending) ...<Widget>[
            if (state.nurseProfile?.verification != VerificationStatus.approved)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: <Widget>[
                    Icon(Icons.verified_user_outlined, size: 17, color: AppColors.amber),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'حسابك مستني توثيق من الإدارة، وبعدها تقدر تقبل الطلبات.',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: AppColors.amber,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            PrimaryButton(
              label: 'اقبل الطلب',
              icon: Icons.check_rounded,
              loading: _busy,
              enabled: state.nurseProfile?.verification == VerificationStatus.approved,
              onPressed: () => _accept(request),
            ),
          ],
          if (request.status == RequestStatus.accepted) ...<Widget>[
            PrimaryButton(
              label: 'أنا في الطريق',
              icon: Icons.directions_walk_rounded,
              loading: _busy,
              onPressed: () => _onTheWay(request),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'العميل شايف إنك في الطريق، ومستني كود الوصول.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (request.status == RequestStatus.onTheWay) ...<Widget>[
            AppCard(
              borderColor: AppColors.gold,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('كود الوصول', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'اسأل العميل عن الكود اللي في شاشة التتبّع واكتبه هنا.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 12,
                      color: AppColors.navy,
                    ),
                    decoration: const InputDecoration(hintText: '----', counterText: ''),
                    onChanged: (String value) {
                      if (value.length == 4) {
                        _confirmCode(request);
                      }
                    },
                  ),
                  if (_codeError != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      _codeError!,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.red),
                    ),
                  ],
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'تأكيد الوصول',
                    loading: _busy,
                    enabled: _attempts > 0,
                    onPressed: () => _confirmCode(request),
                  ),
                ],
              ),
            ),
          ],
          if (request.status == RequestStatus.arrived) ...<Widget>[
            const AppCard(
              color: AppColors.greenSoft,
              borderColor: Color(0x331E8A5B),
              child: Row(
                children: <Widget>[
                  Icon(Icons.timer_outlined, color: AppColors.green),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'الزيارة شغالة — الكود اتحقق صح.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'خلّص الزيارة',
              icon: Icons.task_alt_rounded,
              loading: _busy,
              onPressed: () => _finish(request),
            ),
          ],
          if (request.status == RequestStatus.completed)
            AppCard(
              color: AppColors.greenSoft,
              borderColor: const Color(0x331E8A5B),
              child: Column(
                children: <Widget>[
                  const Icon(Icons.verified_rounded, color: AppColors.green, size: 28),
                  const SizedBox(height: 8),
                  Text(
                    'الزيارة خلصت',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'اتضاف ${money(request.nurseShare)} على رصيدك.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
