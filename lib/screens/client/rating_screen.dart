import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';

/// تقييم الزيارة بعد ما تخلص.
class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key, required this.request});

  final ServiceRequest request;

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  final TextEditingController _note = TextEditingController();
  final Set<String> _tags = <String>{};
  int _stars = 0;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_stars == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختار عدد النجوم الأول')),
      );
      return;
    }
    setState(() => _saving = true);
    await AppScope.read(context).submitRating(
          request: widget.request,
          stars: _stars,
          tags: _tags.toList(),
          note: _note.text.trim(),
        );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('شكرًا! تقييمك اتسجل')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
      appBar: AppBar(title: const Text('قيّم الزيارة')),
      body: ScreenBody(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppCard(
              child: Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(
                      initials(widget.request.nurseName ?? ''),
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
                        Text(
                          widget.request.nurseName ?? 'الممرض',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          widget.request.serviceName,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Center(
              child: Text(
                'الزيارة كانت إزاي؟',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(5, (int index) {
                final int value = index + 1;
                final bool filled = value <= _stars;
                return IconButton(
                  onPressed: () => setState(() => _stars = value),
                  iconSize: 40,
                  icon: Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    color: filled ? AppColors.gold : AppColors.line,
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                _stars == 0
                    ? 'دوس على النجوم'
                    : _stars >= 4
                        ? 'ممتاز، شكرًا!'
                        : _stars == 3
                            ? 'تمام'
                            : 'نعتذر، هنراجع التجربة',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'إيه اللي عجبك؟',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kRatingTags.map((String tag) {
                final bool selected = _tags.contains(tag);
                return GestureDetector(
                  onTap: () => setState(() {
                    if (selected) {
                      _tags.remove(tag);
                    } else {
                      _tags.add(tag);
                    }
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.gold : AppColors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: selected ? AppColors.gold : AppColors.line),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.navyDeep : AppColors.ink,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const Text(
              'ملاحظة (اختياري)',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'اكتب تجربتك في سطرين'),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'ابعت التقييم',
              loading: _saving,
              enabled: _stars > 0,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
