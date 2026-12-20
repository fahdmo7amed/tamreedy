import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'rating_screen.dart';

/// تتبّع الزيارة + كود الوصول.
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  Timer? _timer;
  Timer? _statusTimer;
  bool _askedToRate = false;
  bool _rated = false;

  @override
  void initState() {
    super.initState();
    // تحديث كل ٣ ثواني: أي تغيير من ناحية الممرض بيظهر هنا.
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        AppScope.read(context).refresh();
      }
    });
    // حالة الطلب على السيرفر: أول ما الممرض يعلّم «تمت الزيارة» بنسأل المريض
    // يقيّم. الاستدعاء ده شغال للجهاز اللي معاه رقم الطلب بس.
    _statusTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _checkRating();
      _refreshSupplies();
    });
    _refreshSupplies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRating());
  }

  String? _suppliesNote;
  List<Map<String, dynamic>> _items = const <Map<String, dynamic>>[];

  Future<void> _refreshSupplies() async {
    final RemoteRequests remote = AppScope.read(context).remote;
    final Map<String, dynamic>? row = await remote.requestStatus(widget.requestId);
    final List<Map<String, dynamic>> items = await remote.requestItems(widget.requestId);
    if (mounted && items.isNotEmpty && items.length != _items.length) {
      setState(() => _items = items);
    }
    final String? note = row?['supplies_note']?.toString();
    if (!mounted) {
      return;
    }
    if ((note ?? '').isNotEmpty && note != _suppliesNote) {
      setState(() => _suppliesNote = note);
    }
  }

  Future<void> _checkRating() async {
    if (!mounted || _askedToRate || _rated) {
      return;
    }
    final Map<String, dynamic>? row =
        await AppScope.read(context).remote.requestStatus(widget.requestId);
    if (row == null || !mounted) {
      return;
    }
    final String status = (row['status'] ?? '').toString();
    final bool alreadyRated = row['rating'] != null;
    if (alreadyRated) {
      setState(() => _rated = true);
      return;
    }
    if (status != 'completed' && status != 'done') {
      return;
    }
    setState(() => _askedToRate = true);
    await _showRatingSheet();
  }

  Future<void> _showRatingSheet() async {
    int stars = 5;
    final TextEditingController note = TextEditingController();
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('الزيارة خلصت', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'قيّم الممرض عشان نساعد غيرك.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  for (int i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setSheet(() => stars = i),
                      icon: Icon(
                        i <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                        color: AppColors.gold,
                        size: 32,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: note,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'ملاحظة قصيرة (اختياري)',
                ),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'ابعت التقييم',
                onPressed: () async {
                  try {
                    final bool ok = await AppScope.read(context)
                        .remote
                        .rateRequest(widget.requestId, stars, note.text.trim());
                    if (context.mounted) {
                      Navigator.of(context).pop(ok);
                    }
                  } catch (_) {
                    if (context.mounted) {
                      Navigator.of(context).pop(false);
                    }
                  }
                },
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('مش دلوقتي'),
              ),
            ],
          ),
        ),
      ),
    );
    note.dispose();
    if (!mounted) {
      return;
    }
    if (saved == true) {
      setState(() => _rated = true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _statusTimer?.cancel();
    super.dispose();
  }

  ServiceRequest? _find(AppState state) {
    for (final ServiceRequest request in state.clientRequests) {
      if (request.id == widget.requestId) {
        return request;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ServiceRequest? request = _find(state);

    if (request == null) {
      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(title: const Text('تتبّع الزيارة')),
        body: const Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('تتبّع الزيارة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          _StatusHeader(request: request),
          const SizedBox(height: 16),
          if (request.status == RequestStatus.accepted ||
              request.status == RequestStatus.onTheWay ||
              request.status == RequestStatus.arrived) ...<Widget>[
            _ArrivalCodeCard(request: request),
            const SizedBox(height: 16),
          ],
          if (request.nurseName != null) ...<Widget>[
            _NurseCard(request: request),
            const SizedBox(height: 16),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('تفاصيل الزيارة', style: Theme.of(context).textTheme.titleMedium),
                const Divider(height: 22),
                InfoRow(label: 'الخدمة', value: request.serviceName, icon: Icons.medical_services_outlined),
                InfoRow(label: 'السعر', value: money(request.price), icon: Icons.payments_outlined),
                if (_items.isNotEmpty)
                  ..._items.map((Map<String, dynamic> i) => InfoRow(
                        label: '${i['name']} × ${i['quantity']}',
                        value: money(((i['line_total'] as num?) ?? 0).toDouble()),
                        icon: Icons.shopping_bag_outlined,
                      )),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    _items.isEmpty
                        ? 'السعر للخدمة فقط — الأدوية والمستلزمات على المريض.'
                        : 'السعر يشمل الخدمة والمستلزمات المطلوبة — أي أدوية إضافية على المريض.',
                    style: const TextStyle(
                        fontFamily: 'Cairo', fontSize: 11, color: AppColors.muted),
                  ),
                ),
                InfoRow(label: 'المحافظة', value: request.governorate, icon: Icons.place_outlined),
                InfoRow(label: 'العنوان', value: request.address, icon: Icons.home_outlined),
                InfoRow(
                  label: 'الميعاد',
                  value: '${relativeDayLabel(request.day)} · ${request.slot}',
                  icon: Icons.schedule_outlined,
                ),
                if (request.notes.isNotEmpty)
                  InfoRow(label: 'ملاحظات', value: request.notes, icon: Icons.sticky_note_2_outlined),
                if (_suppliesNote != null && _suppliesNote!.isNotEmpty)
                  InfoRow(
                    label: 'مستلزمات مطلوبة',
                    value: _suppliesNote!,
                    icon: Icons.shopping_bag_outlined,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Timeline(request: request),
          const SizedBox(height: 20),
          if (request.status == RequestStatus.pending) ...<Widget>[
            SecondaryButton(
              label: 'إلغاء الطلب',
              icon: Icons.close_rounded,
              danger: true,
              onPressed: () => _cancel(request),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'بندور على ممرض متاح في ${request.governorate}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (request.status == RequestStatus.completed) ...<Widget>[
            FutureBuilder<Rating?>(
              future: state.ratingFor(request),
              builder: (BuildContext context, AsyncSnapshot<Rating?> snapshot) {
                final Rating? rating = snapshot.data;
                if (rating != null) {
                  return AppCard(
                    color: AppColors.greenSoft,
                    borderColor: const Color(0x331E8A5B),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.check_circle_rounded, color: AppColors.green),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'شكرًا لتقييمك — ${rating.stars} من ٥',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return PrimaryButton(
                  label: 'قيّم الزيارة',
                  icon: Icons.star_outline_rounded,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) => RatingScreen(request: request),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _cancel(ServiceRequest request) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('إلغاء الطلب؟', style: TextStyle(fontFamily: 'Cairo', fontSize: 17)),
        content: const Text(
          'لو ألغيت دلوقتي مفيش ممرض هيتحرك ليك.',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 13.5),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع', style: TextStyle(fontFamily: 'Cairo', color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('إلغاء الطلب', style: TextStyle(fontFamily: 'Cairo', color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await AppScope.read(context).cancelRequest(request);
    }
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    String headline;
    String sub;
    IconData icon;

    switch (request.status) {
      case RequestStatus.pending:
        headline = 'بندور على ممرض';
        sub = 'أول ما ممرض يقبل الطلب هتعرف هنا.';
        icon = Icons.search_rounded;
        break;
      case RequestStatus.accepted:
        headline = '${request.nurseName ?? 'الممرض'} قبل الطلب';
        sub = 'هيتحرك ليك في الميعاد المتفق عليه.';
        icon = Icons.check_circle_outline_rounded;
        break;
      case RequestStatus.onTheWay:
        headline = 'الممرض في الطريق';
        sub = 'استنى الممرض، واديله كود الوصول عند الباب.';
        icon = Icons.directions_walk_rounded;
        break;
      case RequestStatus.arrived:
        headline = 'الممرض وصل';
        sub = 'الزيارة بدأت دلوقتي.';
        icon = Icons.home_rounded;
        break;
      case RequestStatus.completed:
        headline = 'الزيارة خلصت';
        sub = 'يارب تكون ارتحت. قيّم الممرض لو سمحت.';
        icon = Icons.task_alt_rounded;
        break;
      case RequestStatus.cancelled:
        headline = 'الطلب ملغي';
        sub = 'تقدر تعمل طلب جديد في أي وقت.';
        icon = Icons.cancel_outlined;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[AppColors.navy, AppColors.navySoft],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0x1FC8933A),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: AppColors.gold, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  headline,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
              StatusChip(status: request.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            sub,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              color: AppColors.goldSoft,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArrivalCodeCard extends StatelessWidget {
  const _ArrivalCodeCard({required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.white,
      borderColor: AppColors.gold,
      child: Column(
        children: <Widget>[
          const Text(
            'كود الوصول',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          CodeBoxes(code: request.arrivalCode),
          const SizedBox(height: 12),
          Text(
            'الممرض بيطلب منك الكود ده عند الباب — متديش لحد تاني.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _NurseCard extends StatelessWidget {
  const _NurseCard({required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              initials(request.nurseName ?? ''),
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.gold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('الممرض المسؤول', style: Theme.of(context).textTheme.bodySmall),
                Text(
                  request.nurseName ?? '',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_rounded, color: AppColors.green, size: 20),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.request});

  final ServiceRequest request;

  int get _reached {
    switch (request.status) {
      case RequestStatus.pending:
        return 1;
      case RequestStatus.accepted:
        return 2;
      case RequestStatus.onTheWay:
        return 3;
      case RequestStatus.arrived:
        return 4;
      case RequestStatus.completed:
        return 5;
      case RequestStatus.cancelled:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    const List<String> steps = <String>[
      'تم إنشاء الطلب',
      'ممرض قبل الطلب',
      'الممرض في الطريق',
      'وصل وبدأ الزيارة',
      'الزيارة خلصت',
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('حالة الطلب', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          ...List<Widget>.generate(steps.length, (int index) {
            final bool done = index < _reached;
            final bool current = index == _reached - 1;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Column(
                  children: <Widget>[
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: done ? AppColors.gold : AppColors.cream,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: done ? AppColors.gold : AppColors.line,
                          width: 1.4,
                        ),
                      ),
                      child: done
                          ? const Icon(Icons.check_rounded, size: 11, color: AppColors.navyDeep)
                          : null,
                    ),
                    if (index != steps.length - 1)
                      Container(
                        width: 1.6,
                        height: 26,
                        color: done ? AppColors.gold : AppColors.line,
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    steps[index],
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                      color: done ? AppColors.navy : AppColors.muted,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
