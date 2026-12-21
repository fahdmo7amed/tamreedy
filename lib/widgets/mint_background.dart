import 'dart:math' as math;

import 'package:flutter/material.dart';

/// خلفية المنتج: تدرّج نعناعي هادي + أيقونات طبية بيضاء باهتة في الأركان
/// تحت، مرسومة بالكود (مش صورة) عشان تطلع نضيفة على أي مقاس شاشة.
class MintBackground extends StatelessWidget {
  const MintBackground({super.key, required this.child, this.quiet = false});

  final Widget child;

  /// نسخة أهدى للطواقم (ممرض/مشرف): نفس التدرّج بأيقونات أخف.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFFDFF3EF), Color(0xFFCDEAE6)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _MedicalIconsPainter(quiet: quiet)),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _MedicalIconsPainter extends CustomPainter {
  const _MedicalIconsPainter({required this.quiet});

  final bool quiet;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double alpha = quiet ? 0.30 : 0.55;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = quiet ? 3.4 : 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: alpha);
    final Paint fill = Paint()..color = Colors.white.withValues(alpha: alpha * 0.55);

    // الأيقونات كلها في النص السفلي والأركان، فمفيش حاجة تحت النص أو الكروت.
    _heart(canvas, stroke, Offset(w * 0.12, h * 0.845), w * 0.16);
    _syringe(canvas, stroke, Offset(w * 0.33, h * 0.905), w * 0.14);
    _pill(canvas, stroke, fill, Offset(w * 0.72, h * 0.885), w * 0.16);
    _cross(canvas, stroke, Offset(w * 0.90, h * 0.945), w * 0.09);
    _cross(canvas, stroke, Offset(w * 0.07, h * 0.72), w * 0.055);
    _pill(canvas, stroke, fill, Offset(w * 0.94, h * 0.76), w * 0.085);
  }

  /// قلب + خط النبض.
  void _heart(Canvas canvas, Paint paint, Offset center, double size) {
    final double s = size / 2;
    final Path path = Path()
      ..moveTo(center.dx, center.dy + s * 0.85)
      ..cubicTo(center.dx - s * 1.5, center.dy - s * 0.15,
          center.dx - s * 0.55, center.dy - s * 1.25, center.dx, center.dy - s * 0.35)
      ..cubicTo(center.dx + s * 0.55, center.dy - s * 1.25,
          center.dx + s * 1.5, center.dy - s * 0.15, center.dx, center.dy + s * 0.85);
    canvas.drawPath(path, paint);

    final Path ecg = Path()
      ..moveTo(center.dx - s * 0.9, center.dy + s * 0.05)
      ..lineTo(center.dx - s * 0.35, center.dy + s * 0.05)
      ..lineTo(center.dx - s * 0.12, center.dy - s * 0.42)
      ..lineTo(center.dx + s * 0.12, center.dy + s * 0.42)
      ..lineTo(center.dx + s * 0.34, center.dy + s * 0.05)
      ..lineTo(center.dx + s * 0.9, center.dy + s * 0.05);
    canvas.drawPath(ecg, paint);
  }

  /// سرنجة مائلة.
  void _syringe(Canvas canvas, Paint paint, Offset center, double size) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 4);
    final double s = size / 2;
    final RRect barrel = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 2, height: s * 0.62),
      Radius.circular(s * 0.12),
    );
    canvas.drawRRect(barrel, paint);
    canvas.drawLine(Offset(s * 1.0, 0), Offset(s * 1.45, 0), paint);
    canvas.drawLine(Offset(-s * 1.0, 0), Offset(-s * 1.45, 0), paint);
    canvas.drawLine(Offset(-s * 1.45, -s * 0.3), Offset(-s * 1.45, s * 0.3), paint);
    for (int i = -1; i <= 1; i++) {
      final double x = s * 0.28 * i;
      canvas.drawLine(Offset(x, -s * 0.31), Offset(x, s * 0.31), paint);
    }
    canvas.restore();
  }

  /// كبسولة دواء مائلة بنصين.
  void _pill(Canvas canvas, Paint paint, Paint fill, Offset center, double size) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 5);
    final double s = size / 2;
    final RRect capsule = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 2.2, height: s * 0.9),
      Radius.circular(s * 0.45),
    );
    canvas.drawRRect(capsule, paint);
    canvas.save();
    canvas.clipRRect(capsule);
    canvas.drawRect(
      Rect.fromLTRB(-s * 1.2, -s * 0.6, 0, s * 0.6),
      fill,
    );
    canvas.restore();
    canvas.drawLine(Offset.zero, Offset(0, -s * 0.45), paint);
    canvas.drawLine(Offset.zero, Offset(0, s * 0.45), paint);
    canvas.restore();
  }

  /// صليب طبي.
  void _cross(Canvas canvas, Paint paint, Offset center, double size) {
    final double s = size / 2;
    final double arm = s * 0.42;
    canvas.drawLine(Offset(center.dx - s, center.dy), Offset(center.dx + s, center.dy), paint);
    canvas.drawLine(Offset(center.dx, center.dy - s), Offset(center.dx, center.dy + s), paint);
    canvas.drawCircle(center, arm * 0.35, paint);
  }

  @override
  bool shouldRepaint(covariant _MedicalIconsPainter oldDelegate) => oldDelegate.quiet != quiet;
}

/// سكافولد جاهز بالخلفية النعناعية: بديل مباشر لـ Scaffold في شاشات المريض
/// والممرض، عشان الخلفية تبقى في كل الشاشات مش في الإطار بس.
class MintScaffold extends StatelessWidget {
  const MintScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.quiet = false,
    this.resizeToAvoidBottomInset,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final bool quiet;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: quiet ? const Color(0xFFEAF5F2) : const Color(0xFFDFF3EF),
      appBar: appBar,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: MintBackground(quiet: quiet, child: body),
    );
  }
}
