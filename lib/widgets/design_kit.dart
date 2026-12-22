import 'dart:math' as math;

import 'package:flutter/material.dart';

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
                          ? const Color(0xD9FFFFFF)
                          : AppColors.amberDeep,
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
                          ? const Color(0xCCFFFFFF)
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
          colors: [AppColors.heroFallbackTop, AppColors.heroFallbackBottom],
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
    this.color = AppColors.amber,
    this.tint = AppColors.amberTint,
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
    this.color = AppColors.amberDeep,
    this.tint = AppColors.amberTint,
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

/// عدّاد الأيام: دايرة كبيرة، مسار فاتح وجزء منجز بلون البراند بتدرّج خفيف.
class DayRing extends StatelessWidget {
  const DayRing({
    super.key,
    required this.value,
    required this.center,
    this.caption,
    this.label,
    this.footer,
    this.size = 190,
  });

  /// من ٠ لـ١.
  final double value;

  /// الرقم الكبير في نص الدايرة.
  final String center;

  /// السطر الصغير تحته: «من ٣٠».
  final String? caption;

  /// السطر الصغير فوق الرقم: «يوم».
  final String? label;

  /// سطر صغير تحت الرقم: «المرحلة الأولى / التصنيع».
  final String? footer;
  final double size;

  static const double _stroke = 8;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(value: value.clamp(0.0, 1.0)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (label != null) ...[
                Text(
                  label!,
                  style: text.label.copyWith(
                    color: AppColors.faint,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
              ],
              // الرقم وكلمة «من ٣٠» في نفس السطر، مش تحت بعض، وبنفس الحجم
              // والوزن عشان يتقروا كسطر واحد.
              Padding(
                padding: EdgeInsets.symmetric(horizontal: size * 0.16),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      center,
                      maxLines: 1,
                      style: text.numeral.copyWith(
                        color: AppColors.heading,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    if (caption != null) ...[
                      const SizedBox(width: AppSpace.s4),
                      Text(
                        caption!,
                        maxLines: 1,
                        style: text.numeral.copyWith(
                          color: AppColors.heading,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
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
                  style: text.label.copyWith(
                    color: AppColors.faint,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.value});

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = DayRing._stroke;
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
      ..color = AppColors.ringTrack;
    canvas.drawArc(rect, 0, 6.28318530718, false, track);

    if (value <= 0) return;
    // البداية من فوق، والاتجاه مع عقارب الساعة.
    const start = -1.5707963267948966;
    final sweep = 6.28318530718 * value;
    // التدرّج على طول القوس نفسه: دافي في الأول وبني البراند في الآخر،
    // عشان القوس القصير يبان لون دافي مش بقعة غامقة.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: [
          AppColors.amber.withValues(alpha: 0.06),
          AppColors.amber.withValues(alpha: 0.55),
          AppColors.amber,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawArc(rect, start, sweep, false, arc);
    // نقطة صغيرة عند نهاية القوس: تخلّي البداية تبان مقصودة مش بقعة.
    final radius = rect.width / 2;
    final end = start + sweep;
    canvas.drawCircle(
      Offset(
        rect.center.dx + radius * math.cos(end),
        rect.center.dy + radius * math.sin(end),
      ),
      4,
      Paint()..color = AppColors.amberDeep,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.value != value;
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
            colors: [AppColors.amberSoft, AppColors.amberDeep],
          ),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26A9761F),
              blurRadius: 12,
              offset: Offset(0, 4),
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
