import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'tracking_screen.dart';

/// طلبات العميل.
class ClientOrdersScreen extends StatelessWidget {
  const ClientOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<ServiceRequest> requests = state.clientRequests;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('طلباتي', style: Theme.of(context).textTheme.headlineMedium),
                Text(
                  requests.isEmpty ? 'مفيش طلبات لسه' : '${requests.length} طلب',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: requests.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'مفيش طلبات',
                    message: 'أول ما تطلب زيارة هتلاقيها هنا مع حالتها.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: requests.length,
                    separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 12),
                    itemBuilder: (BuildContext context, int index) {
                      final ServiceRequest request = requests[index];
                      return AppCard(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext context) => TrackingScreen(requestId: request.id),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    request.serviceName,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                StatusChip(status: request.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: <Widget>[
                                const Icon(Icons.event_outlined, size: 15, color: AppColors.muted),
                                const SizedBox(width: 6),
                                Text(
                                  '${relativeDayLabel(request.day)} · ${request.slot}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: <Widget>[
                                const Icon(Icons.place_outlined, size: 15, color: AppColors.muted),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${request.governorate} · ${request.address}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                Text(
                                  money(request.price),
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.goldDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
