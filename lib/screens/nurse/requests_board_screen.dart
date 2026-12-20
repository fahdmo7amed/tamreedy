import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/location.dart';
import '../../widgets/common.dart';

/// «الطلبات»: الممرض يشوف طلبات محافظته والمحافظات المجاورة، مرتبة
/// بالأقرب لموقعه الحالي، ويحجز الطلب. المشرف يشوف كل المحافظات مع فلتر.
class RequestsBoardScreen extends StatefulWidget {
  const RequestsBoardScreen({super.key, this.adminMode = false, this.embedded = false});

  final bool adminMode;
  final bool embedded;

  @override
  State<RequestsBoardScreen> createState() => _RequestsBoardScreenState();
}

class _RequestsBoardScreenState extends State<RequestsBoardScreen> {
  int _attempt = 0;
  String? _busyId;
  String _filter = '';
  Fix? _fix;
  String? _fixReason;
  bool _locating = false;
  List<PendingItem> _pending = const <PendingItem>[];
  bool _pendingLoading = true;
  String? _pendingError;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.adminMode) {
      _boot();
      // القايمة بتيجي من دالة على السيرفر، فبنطلبها كل ٢٠ ثانية.
      _timer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _boot() async {
    await _locate();
    await _refresh();
  }

  Future<void> _refresh() async {
    if (widget.adminMode || !mounted) {
      return;
    }
    final AppState state = AppScope.read(context);
    try {
      final List<PendingItem> items =
          await state.remote.pendingForNurse(lat: _fix?.lat, lng: _fix?.lng);
      if (!mounted) {
        return;
      }
      setState(() {
        _pending = items;
        _pendingError = null;
        _pendingLoading = false;
      });
    } on BackendUnavailable catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _pendingError = error.message;
        _pendingLoading = false;
      });
    }
  }

  Future<void> _complete(SharedRequest request) async {
    final AppState state = AppScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busyId = request.id);
    try {
      final bool ok = await state.remote.completeRequest(request.id);
      messenger.showSnackBar(
        SnackBar(content: Text(ok ? 'تمت الزيارة. شكرًا.' : 'مش قادرين نسجلها. جرب تاني.')),
      );
      await _refresh();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Future<void> _claimPending(PendingItem item) async {
    final AppState state = AppScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busyId = item.id);
    try {
      final bool won = await state.remote.claimById(item.id);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            won
                ? 'الطلب بقى ليك. بيانات المريض ظهرت تحت في «طلباتي».'
                : 'الطلب اتاخد من ممرض تاني',
          ),
        ),
      );
      await _refresh();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Future<void> _locate() async {
    if (_locating) {
      return;
    }
    setState(() => _locating = true);
    final FixResult result = await readFix();
    if (!mounted) {
      return;
    }
    setState(() {
      _locating = false;
      _fix = result.fix;
      _fixReason = result.reason;
    });
  }

  double? _km(SharedRequest request) {
    final Fix? fix = _fix;
    if (fix == null || request.lat == null || request.lng == null) {
      return null;
    }
    return distanceKm(fix.lat, fix.lng, request.lat!, request.lng!);
  }

  /// الأقرب الأول. اللي ملهوش إحداثيات آخر القايمة.
  List<SharedRequest> _sortedByDistance(List<SharedRequest> rows) {
    final List<SharedRequest> copy = List<SharedRequest>.of(rows);
    copy.sort((SharedRequest a, SharedRequest b) {
      final double? da = _km(a);
      final double? db = _km(b);
      if (da == null && db == null) {
        return b.createdAt.compareTo(a.createdAt);
      }
      if (da == null) {
        return 1;
      }
      if (db == null) {
        return -1;
      }
      return da.compareTo(db);
    });
    return copy;
  }

  Future<void> _claim(SharedRequest request) async {
    final AppState state = AppScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busyId = request.id);
    try {
      final bool won = await state.claimShared(request);
      messenger.showSnackBar(
        SnackBar(
          content: Text(won ? 'الطلب بقى ليك. اتصل بالمريض وروحله.' : 'الطلب اتاخد من ممرض تاني'),
        ),
      );
      if (mounted) {
        setState(() => _attempt++);
      }
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Future<void> _openMaps(SharedRequest request) async {
    final String query = '${request.governorate} ${request.address}'.trim();
    final Uri uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    bool opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('مفيش تطبيق خرائط على الجهاز. العنوان مكتوب فوق، اعمله نسخ.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final RemoteRequests remote = state.remote;

    if (!widget.adminMode && remote.isConfigured) {
      return _nurseView(context, remote);
    }

    final Widget body = !remote.isConfigured
        ? _localFallback(state)
        : StreamBuilder<List<SharedRequest>>(
            key: ValueKey<int>(_attempt),
            stream: remote.watchRequests(),
            builder: (BuildContext context, AsyncSnapshot<List<SharedRequest>> snapshot) {
              if (snapshot.hasError) {
                return _errorState(snapshot.error);
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator(color: AppColors.gold));
              }
              List<SharedRequest> rows = snapshot.data ?? <SharedRequest>[];
              if (!widget.adminMode) {
                rows = _sortedByDistance(rows);
              }
              if (widget.adminMode && _filter.isNotEmpty) {
                rows = rows
                    .where((SharedRequest r) => r.governorate == _filter)
                    .toList(growable: false);
              }
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'مفيش طلبات دلوقتي',
                  message: 'أول ما مريض يبعت طلب في نطاقك، هيظهر هنا لوحده.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                itemCount: rows.length,
                separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 12),
                itemBuilder: (BuildContext context, int index) {
                  final SharedRequest request = rows[index];
                  return _RequestCard(
                    request: request,
                    admin: widget.adminMode,
                    mine: request.nurseId != null && request.nurseId == remote.session?.user.id,
                    busy: _busyId == request.id,
                    distance: _km(request),
                    onClaim: () => _claim(request),
                    onMaps: () => _openMaps(request),
                  );
                },
              );
            },
          );

    final Widget list = (!widget.adminMode && _fix == null)
        ? Column(
            children: <Widget>[
              _locationCard(),
              Expanded(child: body),
            ],
          )
        : body;

    if (widget.embedded) {
      return Column(
        children: <Widget>[
          if (widget.adminMode) _filterBar(),
          Expanded(child: list),
        ],
      );
    }

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('الطلبات', style: Theme.of(context).textTheme.headlineMedium),
                      Text(
                        'الأقرب ليك الأول، ومحافظتك والمحافظات المجاورة',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'خروج',
                  icon: const Icon(Icons.logout_rounded, color: AppColors.muted),
                  onPressed: () async {
                    await remote.signOut();
                    if (context.mounted) {
                      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
                    }
                  },
                ),
              ],
            ),
          ),
          if (widget.adminMode) _filterBar(),
          Expanded(child: list),
        ],
      ),
    );
  }

  /// شاشة الممرض: قايمة مجهولة الهوية للطلبات المتاحة + طلباته هو بعد الحجز.
  Widget _nurseView(BuildContext context, RemoteRequests remote) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('الطلبات', style: Theme.of(context).textTheme.headlineMedium),
                      Text(
                        'الأقرب ليك الأول. بيانات المريض بتظهر بعد ما تستلم الطلب.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'تحديث',
                  icon: const Icon(Icons.refresh_rounded, color: AppColors.muted),
                  onPressed: () {
                    _locate();
                    _refresh();
                  },
                ),
              ],
            ),
          ),
          if (_fix == null) _locationCard(),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.gold,
              onRefresh: () async {
                await _locate();
                await _refresh();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                children: <Widget>[
                  if (_pendingLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
                    )
                  else if (_pendingError != null)
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('مش قادرين نجيب الطلبات',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 6),
                          Text(_pendingError!, style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 12),
                          SecondaryButton(
                            label: 'حاول تاني',
                            onPressed: () => _refresh(),
                          ),
                        ],
                      ),
                    )
                  else if (_pending.isEmpty)
                    const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'مفيش طلبات متاحة دلوقتي',
                      message: 'أول ما يوصل طلب في محافظتك أو المحافظات المجاورة هيظهر هنا.',
                    )
                  else
                    ..._pending.map((PendingItem item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _PendingCard(
                            item: item,
                            busy: _busyId == item.id,
                            onClaim: () => _claimPending(item),
                          ),
                        )),
                  StreamBuilder<List<SharedRequest>>(
                    stream: remote.watchRequests(),
                    builder: (BuildContext context, AsyncSnapshot<List<SharedRequest>> snapshot) {
                      final List<SharedRequest> mine = snapshot.data ?? <SharedRequest>[];
                      if (mine.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox(height: 8),
                          Text('طلباتي', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          ...mine.map((SharedRequest request) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _RequestCard(
                                  request: request,
                                  admin: false,
                                  mine: true,
                                  busy: _busyId == request.id,
                                  distance: _km(request),
                                  onClaim: () {},
                                  onMaps: () => _openMaps(request),
                                  onComplete: request.status == 'accepted'
                                      ? () => _complete(request)
                                      : null,
                                ),
                              )),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// كارت إذن الموقع: بيشرح إن الترتيب بالمحافظة لحد ما الإذن يتفتح.
  Widget _locationCard() {
    final String reason = _fixReason ?? '';
    final String message;
    if (_locating) {
      message = 'بنجيب موقعك عشان نرتب الطلبات بالأقرب ليك…';
    } else if (reason == 'service') {
      message = 'خدمة الموقع مقفولة على الموبايل. الطلبات دلوقتي مرتبة بالمحافظة. افتح الموقع عشان نرتبها بالأقرب ليك.';
    } else if (reason == 'deniedForever') {
      message = 'إذن الموقع مرفوض. الطلبات مرتبة بالمحافظة. من إعدادات التطبيق تقدر تسمح بالموقع، وبعدها نرتبها بالأقرب ليك.';
    } else {
      message = 'مسموش لنا نعرف موقعك، فالطلبات مرتبة بالمحافظة. اسمح بالموقع عشان نرتبها بالأقرب ليك.';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: AppCard(
        color: AppColors.amberSoft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.location_off_outlined, color: AppColors.amber),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'الترتيب بالمحافظة',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            SecondaryButton(
              label: reason == 'service' || reason == 'deniedForever'
                  ? 'افتح إعدادات الموقع'
                  : 'اسمح بالموقع',
              icon: Icons.my_location_rounded,
              onPressed: _locating
                  ? null
                  : () async {
                      if (reason == 'service' || reason == 'deniedForever') {
                        await openLocationSettingsFor(reason);
                      }
                      await _locate();
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DropdownButtonFormField<String>(
        value: _filter.isEmpty ? null : _filter,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'فلتر المحافظة',
          prefixIcon: Icon(Icons.filter_alt_outlined, size: 18),
        ),
        items: <DropdownMenuItem<String>>[
          const DropdownMenuItem<String>(value: '', child: Text('كل المحافظات')),
          ...kGovernorates
              .map((String g) => DropdownMenuItem<String>(value: g, child: Text(g))),
        ],
        onChanged: (String? value) => setState(() => _filter = value ?? ''),
      ),
    );
  }

  Widget _errorState(Object? error) {
    final String message = error is BackendUnavailable
        ? error.message
        : 'حصلت مشكلة وإحنا بنجيب الطلبات. حاول تاني.';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.cloud_off_rounded, color: AppColors.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'مش قادرين نجيب الطلبات',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(message, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'حاول تاني',
                onPressed: () => setState(() => _attempt++),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _localFallback(AppState state) {
    final List<ServiceRequest> local = state.pendingRequests;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        AppCard(
          color: AppColors.amberSoft,
          child: Row(
            children: <Widget>[
              const Icon(Icons.info_outline_rounded, color: AppColors.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'السيرفر المشترك مش متظبط على النسخة دي، فالطلبات بتتسجل على الجهاز بس.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (local.isEmpty)
          const EmptyState(
            icon: Icons.inbox_outlined,
            title: 'مفيش طلبات لسه',
            message: 'الطلبات اللي بتتعمل على الجهاز ده هتظهر هنا.',
          )
        else
          ...local.map((ServiceRequest request) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _LocalRequestCard(request: request),
              )),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.admin,
    required this.mine,
    required this.busy,
    required this.distance,
    required this.onClaim,
    required this.onMaps,
    this.onComplete,
  });

  final SharedRequest request;
  final bool admin;
  final bool mine;
  final bool busy;
  final double? distance;
  final VoidCallback onClaim;
  final VoidCallback onMaps;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final bool showDetails = admin || mine;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  request.patientName.isEmpty ? 'مريض' : request.patientName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _StatusPill(status: request.status),
            ],
          ),
          const SizedBox(height: 6),
          if (request.service.isNotEmpty) InfoRow(label: 'الخدمة', value: request.service),
          InfoRow(label: 'المحافظة', value: request.governorate),
          if (!admin)
            InfoRow(
              label: 'المسافة',
              value: distance == null ? 'المسافة غير معروفة' : kmLabel(distance!),
            ),
          if (showDetails && request.phone.isNotEmpty)
            InfoRow(label: 'التليفون', value: request.phone),
          if (showDetails && request.address.isNotEmpty)
            InfoRow(label: 'العنوان', value: request.address),
          if (request.notes.isNotEmpty) InfoRow(label: 'ملاحظات', value: request.notes),
          InfoRow(
            label: 'وصل',
            value: '${dayLabelLong(request.createdAt)} · ${clockLabel(request.createdAt)}',
          ),
          if (admin && request.nurseName != null && request.nurseName!.isNotEmpty)
            InfoRow(label: 'اخده', value: request.nurseName!),
          if (admin && request.acceptedAt != null)
            InfoRow(
              label: 'وقت القبول',
              value: '${dayLabelLong(request.acceptedAt!)} · ${clockLabel(request.acceptedAt!)}',
            ),
          if (request.isPending && !admin) ...<Widget>[
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'استلم الطلب',
              loading: busy,
              onPressed: busy ? null : onClaim,
            ),
          ] else if (showDetails) ...<Widget>[
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'افتح الموقع على الخريطة',
              icon: Icons.map_outlined,
              onPressed: onMaps,
            ),
            if (onComplete != null) ...<Widget>[
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'تمت الزيارة',
                loading: busy,
                onPressed: busy ? null : onComplete,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.item, required this.busy, required this.onClaim});

  final PendingItem item;
  final bool busy;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('طلب جديد', style: Theme.of(context).textTheme.titleMedium),
              ),
              _StatusPill(status: 'pending'),
            ],
          ),
          const SizedBox(height: 6),
          if (item.service.isNotEmpty) InfoRow(label: 'الخدمة', value: item.service),
          InfoRow(label: 'المحافظة', value: item.governorate),
          InfoRow(
            label: 'المسافة',
            value: item.distanceKm == null ? 'المسافة غير معروفة' : kmLabel(item.distanceKm!),
          ),
          InfoRow(
            label: 'وصل',
            value: '${dayLabelLong(item.createdAt)} · ${clockLabel(item.createdAt)}',
          ),
          const SizedBox(height: 6),
          Text(
            'الاسم والتليفون والعنوان بيظهروا بعد ما تستلم الطلب.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'استلم الطلب',
            loading: busy,
            onPressed: busy ? null : onClaim,
          ),
        ],
      ),
    );
  }
}

class _LocalRequestCard extends StatelessWidget {
  const _LocalRequestCard({required this.request});

  final ServiceRequest request;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  request.clientName.isEmpty ? 'مريض' : request.clientName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(status: request.status),
            ],
          ),
          const SizedBox(height: 6),
          InfoRow(label: 'الخدمة', value: request.serviceName),
          InfoRow(label: 'التليفون', value: request.clientPhone),
          InfoRow(label: 'العنوان', value: request.address),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    late Color background;
    late Color foreground;
    late String label;
    switch (status) {
      case 'accepted':
        background = AppColors.goldSoft;
        foreground = AppColors.goldDark;
        label = 'اتاخد';
        break;
      case 'done':
      case 'completed':
        background = AppColors.greenSoft;
        foreground = AppColors.green;
        label = 'خلص';
        break;
      case 'cancelled':
        background = AppColors.redSoft;
        foreground = AppColors.red;
        label = 'ملغي';
        break;
      default:
        background = AppColors.amberSoft;
        foreground = AppColors.amber;
        label = 'مستني';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(30)),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
