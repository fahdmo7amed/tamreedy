import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';

/// شعار «تمريضي»: دايرة كحلية فيها قلب ذهبي والاسم.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 64,
    this.showName = true,
    this.onDark = false,
  });

  final double size;
  final bool showName;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final Color background = onDark ? AppColors.white : AppColors.navy;
    final Color iconColor = onDark ? AppColors.navy : AppColors.gold;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.gold, width: 2),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.favorite_rounded, color: iconColor, size: size * 0.46),
        ),
        if (showName) ...<Widget>[
          SizedBox(height: size * 0.18),
          Text(
            'تمريضي',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: size * 0.42,
              fontWeight: FontWeight.w700,
              color: onDark ? AppColors.white : AppColors.navy,
              height: 1.2,
            ),
          ),
          Text(
            'رعاية تمريضية في بيتك',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: size * 0.19,
              color: onDark ? AppColors.goldSoft : AppColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// زر ذهبي أساسي بعرض الشاشة.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bool active = enabled && !loading && onPressed != null;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: active ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.navyDeep,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.navyDeep),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

/// زر ثانوي بإطار كحلي.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? AppColors.red : AppColors.navy;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 19),
              const SizedBox(width: 8),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// كارت أبيض بحواف مدورة وظل خفيف.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.white,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor ?? AppColors.line),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x0D0B2A4E), blurRadius: 14, offset: Offset(0, 6)),
        ],
      ),
      child: child,
    );
    if (onTap == null) {
      return content;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: content,
    );
  }
}

/// شيب حالة الطلب.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    Color background;
    Color foreground;
    switch (status) {
      case RequestStatus.pending:
        background = AppColors.amberSoft;
        foreground = AppColors.amber;
        break;
      case RequestStatus.accepted:
        background = AppColors.goldSoft;
        foreground = AppColors.goldDark;
        break;
      case RequestStatus.onTheWay:
        background = const Color(0xFFE3ECF7);
        foreground = AppColors.navySoft;
        break;
      case RequestStatus.arrived:
        background = AppColors.greenSoft;
        foreground = AppColors.green;
        break;
      case RequestStatus.completed:
        background = AppColors.greenSoft;
        foreground = AppColors.green;
        break;
      case RequestStatus.cancelled:
        background = AppColors.redSoft;
        foreground = AppColors.red;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(30)),
      child: Text(
        requestStatusLabel(status),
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

/// عنوان قسم.
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.goldDark,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action!,
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

/// صف نجوم للعرض.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.rating, this.size = 15});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.star_rounded, size: size, color: AppColors.gold),
        const SizedBox(width: 3),
        Text(
          ratingText(rating),
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: size * 0.85,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

/// كود الوصول في ٤ مربعات.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({super.key, required this.code, this.filled = true});

  final String code;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final String value = code.padRight(4, '•');
    return Directionality(
      // أرقام الكود تتقرأ من الشمال لليمين عشان الترتيب يبان صح.
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(4, (int index) {
          final String char = index < value.length ? value[index] : '';
          return Container(
            width: 52,
            height: 62,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: filled ? AppColors.navy : AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: filled ? AppColors.navy : AppColors.line, width: 1.4),
            ),
            child: Text(
              char,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: filled ? AppColors.gold : AppColors.muted,
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// حالة فراغ.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 44, color: AppColors.gold),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// سطر معلومة: عنوان + قيمة.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 17, color: AppColors.gold),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// إطار شاشة: خلفية كريمي + محتوى قابل للتمرير.
class ScreenBody extends StatelessWidget {
  const ScreenBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.scrollable = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    if (!scrollable) {
      return Padding(padding: padding, child: child);
    }
    return ListView(
      padding: padding,
      physics: const BouncingScrollPhysics(),
      children: <Widget>[child],
    );
  }
}
