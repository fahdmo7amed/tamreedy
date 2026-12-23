import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';

/// شاشة الممرضة اللي حسابها موقوف بسبب مستحقات متأخرة.
class DuesSuspendedScreen extends StatelessWidget {
  const DuesSuspendedScreen({
    super.key,
    required this.dues,
    required this.onSignOut,
    required this.onRetry,
  });

  final Map<String, dynamic> dues;
  final Future<void> Function() onSignOut;
  final Future<void> Function() onRetry;

  double get _amount {
    // المبلغ اللي وقّف الحساب هو المستحق اللي له تاريخ إقفال.
    final dynamic raw = dues['total_due_dated'] ?? dues['total_due'];
    if (raw is num) {
      return raw.toDouble();
    }
    return double.tryParse('$raw') ?? 0;
  }

  String get _dueDate {
    final String raw = (dues['due_date'] ?? '').toString();
    if (raw.isEmpty) {
      return '';
    }
    final DateTime? d = DateTime.tryParse(raw);
    if (d == null) {
      return raw;
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final String amount = money(_amount);
    return MintScaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
          children: <Widget>[
            const Center(
              child: Icon(Icons.pause_circle_filled_rounded, size: 68, color: AppColors.red),
            ),
            const SizedBox(height: 18),
            Text(
              'حسابك موقوف',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(
              'عليك مستحقات $amount متأخرة${_dueDate.isEmpty ? '' : ' (كانت مستحقة في $_dueDate)'}.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'حوّل المبلغ وكلّم المشرف يرجّعك، وحسابك هيرجع يشتغل على طول.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('التفاصيل', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _Row(label: 'المستحق', value: amount),
                  if (_dueDate.isNotEmpty) _Row(label: 'تاريخ الاستحقاق', value: _dueDate),
                  _Row(
                    label: 'أيام التأخير',
                    value: '${(dues['days_late'] ?? 0)} يوم',
                  ),
                  _Row(
                    label: 'مدة السماح',
                    value: '${(dues['grace_days'] ?? 0)} يوم',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SecondaryButton(
              label: 'حدّث الحالة',
              icon: Icons.refresh_rounded,
              onPressed: () async => onRetry(),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () async => onSignOut(),
              child: const Text(
                'تسجيل خروج',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.muted,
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

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}
