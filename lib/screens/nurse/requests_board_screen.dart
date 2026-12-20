import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// «الطلبات» عند الممرض: كل الطلبات اللي جاية من أي جهاز، وبتتحدث لوحدها.
class RequestsBoardScreen extends StatefulWidget {
  const RequestsBoardScreen({super.key});

  @override
  State<RequestsBoardScreen> createState() => _RequestsBoardScreenState();
}

class _RequestsBoardScreenState extends State<RequestsBoardScreen> {
  int _attempt = 0;
  bool _accepting = false;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final RemoteRequests remote = state.remote;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('الطلبات', style: Theme.of(context).textTheme.headlineMedium),
                      Text(
                        'طلبات المرضى من كل الأجهزة، الأحدث الأول',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: remote.isConfigured ? AppColors.greenSoft : AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        remote.isConfigured ? Icons.wifi_tethering : Icons.wifi_off_rounded,
                        size: 13,
                        color: remote.isConfigured ? AppColors.green : AppColors.amber,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        remote.isConfigured ? 'مباشر' : 'محلي',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: remote.isConfigured ? AppColors.green : AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: !remote.isConfigured
                ? _localFallback(state)
                : StreamBuilder<List<SharedRequest>>(
                    key: ValueKey<int>(_attempt),
                    stream: remote.watchRequests(),
                    builder: (
                      BuildContext context,
                      AsyncSnapshot<List<SharedRequest>> snapshot,
                    ) {
                      if (snapshot.hasError) {
                        return _errorState(snapshot.error);
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(color: AppColors.gold),
                        );
                      }
                      final List<SharedRequest> rows = snapshot.data ?? <SharedRequest>[];
                      if (rows.isEmpty) {
                        return const EmptyState(
                          icon: Icons.inbox_outlined,
                          title: 'مفيش طلبات لسه',
                          message: 'أول ما مريض يبعت طلب، هيظهر هنا لوحده من غير ما تعمل تحديث.',
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        itemCount: rows.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int index) {
                          final SharedRequest request = rows[index];
                          return _RequestCard(
                            request: request,
                            busy: _accepting,
                            onAccept: () => _accept(request),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _accept(SharedRequest request) async {
    final AppState state = AppScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _accepting = true);
    try {
      await state.acceptShared(request);
      messenger.showSnackBar(
        SnackBar(content: Text('تم قبول طلب ${request.patientName}')),
      );
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _accepting = false);
      }
    }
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

  /// لما السيرفر مش متظبط: بنعرض طلبات الجهاز نفسه بدل ما الشاشة تفضل فاضية.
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
                  'السيرفر المشترك مش متظبط على النسخة دي، فالطلبات بتتسجل على الجهاز بس. '
                  'حط رابط المشروع والمفتاح في lib/config/supabase_config.dart.',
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
    required this.busy,
    required this.onAccept,
  });

  final SharedRequest request;
  final bool busy;
  final VoidCallback onAccept;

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
                  request.patientName.isEmpty ? 'مريض' : request.patientName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _StatusPill(status: request.status),
            ],
          ),
          const SizedBox(height: 6),
          if (request.service.isNotEmpty)
            InfoRow(label: 'الخدمة', value: request.service),
          if (request.phone.isNotEmpty) InfoRow(label: 'التليفون', value: request.phone),
          if (request.address.isNotEmpty) InfoRow(label: 'العنوان', value: request.address),
          if (request.notes.isNotEmpty) InfoRow(label: 'ملاحظات', value: request.notes),
          InfoRow(
            label: 'وصل',
            value: '${dayLabelLong(request.createdAt)} · ${clockLabel(request.createdAt)}',
          ),
          if (request.nurseName != null && request.nurseName!.isNotEmpty)
            InfoRow(label: 'اتقبل بواسطة', value: request.nurseName!),
          if (request.isPending) ...<Widget>[
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'قبول الطلب',
              loading: busy,
              onPressed: busy ? null : onAccept,
            ),
          ],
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
        label = 'اتقبل';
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
