import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import 'draft.dart';
import 'review_screen.dart';
import 'service_pick_screen.dart';

/// الخطوة ٣: اليوم والفترة.
class TimeScreen extends StatefulWidget {
  const TimeScreen({super.key, required this.draft});

  final RequestDraft draft;

  @override
  State<TimeScreen> createState() => _TimeScreenState();
}

class _TimeScreenState extends State<TimeScreen> {
  DateTime? _day;
  String? _slot;

  @override
  void initState() {
    super.initState();
    _day = widget.draft.day ?? nextDays().first;
    _slot = widget.draft.slot;
  }

  void _next() {
    widget.draft
      ..day = _day
      ..slot = _slot;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext context) => ReviewScreen(draft: widget.draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<DateTime> days = nextDays();

    return RequestStepScaffold(
      title: 'الميعاد',
      step: 3,
      actionLabel: 'كمّل',
      enabled: _day != null && _slot != null,
      onAction: _next,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('إمتى تحب الزيارة؟', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'الممرض بيتواصل معاك قبلها بنص ساعة.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 10),
              itemBuilder: (BuildContext context, int index) {
                final DateTime date = days[index];
                final bool selected = _day != null && dayIso(_day!) == dayIso(date);
                return GestureDetector(
                  onTap: () => setState(() => _day = date),
                  child: Container(
                    width: 74,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.navy : AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: selected ? AppColors.navy : AppColors.line),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          index == 0 ? 'النهاردة' : weekdayName(date),
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? AppColors.goldSoft : AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}/${date.month}',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: selected ? AppColors.white : AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text('الفترة', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kTimeSlots.map((String slot) {
              final bool selected = _slot == slot;
              return GestureDetector(
                onTap: () => setState(() => _slot = slot),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.gold : AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? AppColors.gold : AppColors.line),
                  ),
                  child: Text(
                    slot,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.navyDeep : AppColors.ink,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.schedule_rounded, size: 16, color: AppColors.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _day == null || _slot == null
                        ? 'اختار اليوم والفترة'
                        : '${dayLabelLong(_day!)} · $_slot',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
