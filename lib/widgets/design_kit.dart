import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/theme.dart';

/// خلفية الصفحة: تدرّج دافي هادي من الكريمي للبيج، مش لون سادة.
class WarmBackdrop extends StatelessWidget {
  const WarmBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.canvasTop, AppColors.canvasBottom],
        ),
      ),
      child: child,
    );
  }
}

/// الهيرو: صورة كبيرة بحواف مدوّرة، وتحتها تدرّج دافي خفيف يخلي النص يبان.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.title,
    this.label,
    this.sub,
    this.image,
    this.topTrailing,
    this.height = 236,
    this.onTap,
  });

  final String title;
  final String? label;
  final String? sub;

  /// صورة الطلب الحقيقية. لو مفيش، بديل دافي مصمم مش فراغ.
  final Widget? image;
  final Widget? topTrailing;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final hasImage = image != null;
    final content = SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          image ?? const _HeroFallback(),
          // التدرّج من تحت لفوق: النص يبان، والصورة تفضل هي البطل.
          // IgnorePointer: التدرّج زينة بس، مايمنعش الضغط على الصورة تحته.
          // من غير صورة مفيش تدرّج غامق: الأرضية الدافية هي الخلفية،
          // والنص بيبقى بالحبر الغامق — مش بلوك غامق.
          if (hasImage)
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    stops: [0, 0.55, 1],
                    colors: [
                      AppColors.heroFadeBottom,
                      AppColors.heroFadeTop,
                      AppColors.heroFadeTop,
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.s18,
              AppSpace.s16,
              AppSpace.s18,
              AppSpace.s18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (topTrailing != null)
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: topTrailing,
                  ),
                const Spacer(),
                if (label != null)
                  Text(
                    label!,
                    style: text.label.copyWith(
                      color: hasImage
                          ? AppColors.white.withValues(alpha: 0.85)
                          : AppColors.primary,
                    ),
                  ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.heroTitle.copyWith(
                    color: hasImage ? AppColors.white : AppColors.heading,
                  ),
                ),
                if (sub != null && sub!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    sub!.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.label.copyWith(
                      color: hasImage
                          ? AppColors.white.withValues(alpha: 0.8)
                          : AppColors.muted,
                      height: 1.7,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: content,
    );
    if (onTap == null) return clipped;
    return GestureDetector(onTap: onTap, child: clipped);
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback();

  @override
  Widget build(BuildContext context) {
    // من غير صورة: أرضية دافية هادية بس — مفيش أيقونة كبيرة ولا بلوك غامق.
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.inputFill, AppColors.stepTrack],
        ),
      ),
    );
  }
}

/// دايرة ملوّنة بأيقونة رفيعة — بدل نص رمادي لوحده.
class TintedIcon extends StatelessWidget {
  const TintedIcon({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.tint = AppColors.accentSoft,
    this.size = 42,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.48, color: color),
    );
  }
}

/// بادج صغيرة بلون دالّتها: حالة المرحلة، «مستحقة»، «مدفوعة»، عدّاد الصور.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.text,
    this.color = AppColors.primary,
    this.tint = AppColors.accentSoft,
    this.dot = true,
  });

  final String text;
  final Color color;
  final Color tint;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s8,
        AppSpace.s3,
        AppSpace.s8,
        AppSpace.s3,
      ),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpace.s4),
          ],
          Text(
            text,
            style: AppText.of(
              context,
            ).label.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// بادج على الصورة: خلفية شفافة والنص أبيض.
class OnImageBadge extends StatelessWidget {
  const OnImageBadge({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s10,
        AppSpace.s4,
        AppSpace.s10,
        AppSpace.s4,
      ),
      decoration: BoxDecoration(
        color: AppColors.chipOnImage,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        style: AppText.of(
          context,
        ).label.copyWith(color: AppColors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// مقاسات الدايرة في مكان واحد.
const double _kRingStroke = AppSize.journeyDot;
const double _kRingKnobRadius = AppSpace.s5;
const Duration _kRingFillDuration = Duration(seconds: 5);
const double _kRingTextWidthFactor = 0.16;
const double _kRingNumberHeight = 1.15;
const double _kRingFooterHeight = 1.5;

/// عدّاد الأيام: دايرة كبيرة، مسار فاتح وجزء منجز بلون البراند.
///
/// لما `countTo` يتحدد، القوس والرقم بيتحرّكوا مع بعض في ٥ ثواني بـeaseOutCubic
/// مرة واحدة وبعدها بيثبتوا. الحركة جوه الودجت نفسه، فالصفحة مش بتتبني كل فريم.
/// ولو المستخدم قافل الأنيميشن في النظام، القيمة النهائية بتظهر على طول.
class DayRing extends StatefulWidget {
  const DayRing({
    super.key,
    required this.value,
    required this.center,
    this.caption,
    this.label,
    this.footer,
    this.size = 190,
    this.countTo,
    this.formatCount,
  });

  /// من ٠ لـ١.
  final double value;

  /// الرقم الكبير في نص الدايرة (لما مفيش عدّ).
  final String center;

  /// السطر الصغير تحته: «من ٣٠».
  final String? caption;

  /// السطر الصغير فوق الرقم: «يوم».
  final String? label;

  /// سطر صغير تحت الرقم.
  final String? footer;
  final double size;

  /// الرقم اللي العدّ بيوصله. null = مفيش عدّ والرقم ثابت.
  final int? countTo;

  /// طريقة كتابة الرقم وقت العدّ. null = الأرقام العربية زي الأصل.
  final String Function(int)? formatCount;

  @override
  State<DayRing> createState() => _DayRingState();
}

class _DayRingState extends State<DayRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _kRingFillDuration,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.countTo == null || reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _RingArc(progress: _progress, value: widget.value),
            Center(
              child: _RingCenter(
                progress: _progress,
                size: widget.size,
                center: widget.center,
                countTo: widget.countTo,
                formatCount: widget.formatCount,
                label: widget.label,
                caption: widget.caption,
                footer: widget.footer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// القوس لوحده: بيتعاد رسمه بس لما الزاوية تتغيّر، وجوه RepaintBoundary
/// فمابيرسمش باقي الصفحة.
class _RingArc extends StatelessWidget {
  const _RingArc({required this.progress, required this.value});

  final Animation<double> progress;
  final double value;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final animated = (value * progress.value).clamp(0.0, 1.0);
        return CustomPaint(
          painter: _RingPainter(
            value: animated,
            repaintKey: (animated * 360).round(),
          ),
        );
      },
    );
  }
}

/// محتوى الدايرة: الليبل فوق، الرقم في النص، والسطر تحت.
class _RingCenter extends StatelessWidget {
  const _RingCenter({
    required this.progress,
    required this.size,
    required this.center,
    required this.countTo,
    this.formatCount,
    this.label,
    this.caption,
    this.footer,
  });

  final Animation<double> progress;
  final double size;
  final String center;
  final int? countTo;
  final String Function(int)? formatCount;
  final String? label;
  final String? caption;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final numberStyle = text.numeral.copyWith(
      color: AppColors.heading,
      height: _kRingNumberHeight,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: text.caption.copyWith(color: AppColors.faint)),
          const SizedBox(height: AppSpace.s2),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: size * _kRingTextWidthFactor),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                _RingNumber(
                  progress: progress,
                  center: center,
                  countTo: countTo,
                  formatCount: formatCount,
                  style: numberStyle,
                ),
                if (caption != null) ...[
                  const SizedBox(width: AppSpace.s4),
                  Text(caption!, maxLines: 1, style: numberStyle),
                ],
              ],
            ),
          ),
        ),
        if (footer != null) ...[
          const SizedBox(height: AppSpace.s4),
          Text(
            footer!,
            textAlign: TextAlign.center,
            style: text.caption.copyWith(
              color: AppColors.faint,
              height: _kRingFooterHeight,
            ),
          ),
        ],
      ],
    );
  }
}

/// الرقم اللي بيعدّ من صفر للقيمة الحقيقية بنفس قيمة الـcontroller.
class _RingNumber extends StatelessWidget {
  const _RingNumber({
    required this.progress,
    required this.center,
    required this.style,
    this.countTo,
    this.formatCount,
  });

  final Animation<double> progress;
  final String center;
  final int? countTo;
  final String Function(int)? formatCount;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final target = countTo;
    if (target == null) {
      return Text(center, maxLines: 1, style: style);
    }
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Text(
        (formatCount ?? formatCountAr)((target * progress.value).round()),
        maxLines: 1,
        style: style,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.repaintKey});

  final double value;

  /// مفتاح الرسم: بيتغيّر بس لما الزاوية تتغيّر بشكل ملحوظ، فمفيش repaint
  /// من غير سبب.
  final int repaintKey;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = _kRingStroke;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.stepTrack;
    canvas.drawArc(rect, 0, 6.28318530718, false, track);

    if (value <= 0) return;
    // البداية من فوق، والاتجاه مع عقارب الساعة.
    const start = -1.5707963267948966;
    final sweep = 6.28318530718 * value;
    // لون واحد صريح للقوس والنوب — من غير تدرّج، فالطرف بيبان متصل.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary;
    canvas.drawArc(rect, start, sweep, false, arc);
    // نوب صغيرة عند نهاية القوس بنفس لونه بالظبط: تخلّيها تبان علامة
    // مقصودة مهما كانت النسبة.
    final radius = rect.width / 2;
    final end = start + sweep;
    canvas.drawCircle(
      Offset(
        rect.center.dx + radius * math.cos(end),
        rect.center.dy + radius * math.sin(end),
      ),
      _kRingKnobRadius,
      Paint()..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.repaintKey != repaintKey;
}

/// الزرار الأساسي: تدرّج عنبري من عائلة البراند، بعرض الشاشة، وأيقونة شات.
class AmberGradientButton extends StatelessWidget {
  const AmberGradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.height = 54,
    this.showIcon = false,
  });

  final String label;
  final IconData? icon;

  /// الأيقونة بتتشال افتراضيًا: الزرار بيكفي فيه النص.
  final bool showIcon;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [AppColors.ctaTop, AppColors.ctaBottom],
          ),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showIcon && icon != null) ...[
                  Icon(
                    icon,
                    size: AppIconSize.base,
                    color: AppColors.onPrimary,
                  ),
                  const SizedBox(width: AppSpace.s8),
                ],
                Text(
                  label,
                  style: AppText.of(
                    context,
                  ).button.copyWith(color: AppColors.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
