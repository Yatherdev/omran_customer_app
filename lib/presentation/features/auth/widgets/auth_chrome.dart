import 'dart:math' as math;

import 'package:flutter/material.dart';


import '../../../../l10n/app_localizations.dart';
import '../../../../widgets/language_switch.dart';
import '../auth_ui.dart';
import '../../../../core/theme/theme.dart';


/// cubic-bezier solver for the three approved easings.
double _cubicBezier(double x1, double y1, double x2, double y2, double x) {
  double cx(double t) =>
      3 * x1 * t * (1 - t) * (1 - t) + 3 * x2 * t * t * (1 - t) + t * t * t;
  double cy(double t) =>
      3 * y1 * t * (1 - t) * (1 - t) + 3 * y2 * t * t * (1 - t) + t * t * t;
  var t = x;
  for (var i = 0; i < 8; i++) {
    final d = cx(t) - x;
    if (d.abs() < 1e-5) break;
    final dt = cx(t + 0.001) - cx(t - 0.001);
    if (dt.abs() < 1e-6) break;
    t = (t - d / dt).clamp(0.0, 1.0);
  }
  return cy(t);
}

double _easeDraw(double t) => _cubicBezier(0.16, 1, 0.3, 1, t);
double _easeSettle(double t) => _cubicBezier(0.22, 1, 0.36, 1, t);
double _easeDot(double t) => _cubicBezier(0.34, 1.56, 0.64, 1, t);

/// The Omran mark: three concentric rings + centre dot, drawn as geometry
/// from the approved numbers. [progress] 0..1 drives the once-only
/// intro; 1 is the settled frame, identical to the static mark.
class OmranMark extends StatelessWidget {
  const OmranMark({super.key, this.size = 96, this.progress});

  final double size;

  /// null = settled frame. 0..1 = intro timeline (90 frames @60fps).
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(progress: progress),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({this.progress});
  final double? progress;

  // timeline in ms of 1500
  static const _outer = (0.0, 420.0);
  static const _middle = (260.0, 640.0);
  static const _inner = (520.0, 820.0);
  static const _dot = (760.0, 980.0);
  static const _settle = (900.0, 1200.0);

  double _seg(double t, (double, double) range, double Function(double) ease) {
    final p = ((t - range.$1) / (range.$2 - range.$1)).clamp(0.0, 1.0);
    return p <= 0 ? 0 : ease(p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ink = AppColors.heading;
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 / 48 * size.width
      ..strokeCap = StrokeCap.butt;
    final fill = Paint()..color = ink;

    final t = progress == null ? 1500.0 : progress! * 1500.0;
    final u = size.width / 48; // 48-unit box -> pixels
    final c = Offset(size.width / 2, size.height / 2);

    // settle: whole mark 1.04 -> 1.00 between 900 and 1200 ms
    final settleP = _seg(t, _settle, _easeSettle);
    final scale = 1.04 - 0.04 * settleP;

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    canvas.translate(-c.dx, -c.dy);

    void ring(double radius, double sweepDeg, {double startDeg = 325.2}) {
      if (sweepDeg <= 0) return;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius * u),
        startDeg * math.pi / 180,
        sweepDeg * math.pi / 180,
        false,
        stroke,
      );
    }

    // outer ring draws its 339.6 deg arc (seam at 315 deg) f0-f25
    final outerP = _seg(t, _outer, _easeDraw);
    ring(21.6, 339.6 * outerP);

    // middle + inner are closed rings drawing 360 deg, f16-f38 / f31-f49
    final midP = _seg(t, _middle, _easeDraw);
    ring(14.4, 360 * midP, startDeg: -90);
    final innerP = _seg(t, _inner, _easeDraw);
    ring(7.2, 360 * innerP, startDeg: -90);

    // centre dot scales 0->1 with overshoot f46-f59
    final dotP = _seg(t, _dot, _easeDot);
    if (dotP > 0) {
      canvas.drawCircle(c, 2.4 * u * dotP, fill);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.progress != progress;
}

/// Auth screen scaffold: #F0EDE9 ground, 44 action bar, body vertically
/// centred between bar and bottom with 18 bottom padding.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.head,
    this.onBack,
    this.onClose,
    this.bottom,
  });

  final Widget child;

  /// Rendered above the child, under the back row.
  final Widget? head;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: AuthDims.actionBarHeight,
              child: Stack(
                children: [
                  if (onBack != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: AuthDims.edgeInset),
                        child: _BackCircle(onTap: onBack!),
                      ),
                    ),
                  if (onClose != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: AuthDims.edgeInset),
                        child: _GlyphButton(
                          icon: Icons.close,
                          label: AppLocalizations.of(context).close,
                          size: AuthDims.iconXs,
                          color: AppColors.muted,
                          onTap: onClose!,
                        ),
                      ),
                    ),
                  // مفتاح اللغة في كل شاشات الدخول: بيشتغل قبل تسجيل الدخول
                  // والاختيار محفوظ على الجهاز.
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: AuthDims.edgeInset),
                      child: const OmranLanguageSwitch(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.only(
                    start: AuthDims.cardPaddingH,
                    end: AuthDims.cardPaddingH,
                    top: AuthDims.cardPaddingTop,
                    bottom: AuthDims.cardPaddingBottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (head != null) head!,
                    child,
                  ],
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: AppSpace.x6, end: AppSpace.x6, bottom: AuthDims.edgeInset),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}

class _GlyphButton extends StatelessWidget {
  const _GlyphButton(
      {required this.icon,
      required this.onTap,
      required this.label,
      this.size = AuthDims.iconSm,
      this.color = AppColors.heading});
  final IconData icon;
  final VoidCallback onTap;

  /// الاسم اللي قارئ الشاشة بيقوله. الزر أيقونة بس.
  final String label;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: AuthDims.glyphButton,
          height: AuthDims.glyphButton,
          child: Icon(icon, size: size, color: color),
        ),
      ),
    );
  }
}

/// Back control: 40 circle, chip fill, chevron.
class _BackCircle extends StatelessWidget {
  const _BackCircle({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).back,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: AuthDims.backCircle,
          height: AuthDims.backCircle,
          decoration: BoxDecoration(
            color: AppColors.cardTop,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.hairline),
          ),
          // chevron_left في Flutter أصلاً matchTextDirection، فبيقلب لوحده في
          // العربي. أي قلب يدوي هنا هيقلبه مرتين ويرجّعه غلط.
          child: const Icon(Icons.chevron_left,
              size: AppIconSize.lg, color: AppColors.heading),
        ),
      ),
    );
  }
}
