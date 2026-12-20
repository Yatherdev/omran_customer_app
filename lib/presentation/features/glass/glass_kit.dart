import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/kit/app_glyphs.dart';
import '../../../core/theme/theme.dart';

/// خلفية الشاشات: تدرّج كريمي + غسلتين دافيتين.
class GlassPage extends StatelessWidget {
  const GlassPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(0, -0.92),
          end: Alignment(0, 1),
          colors: [
            AppColors.glassPageTop,
            AppColors.glassPageMid,
            AppColors.glassPageBottom,
          ],
          stops: [0, 0.5, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -s.d(170),
            right: -s.d(70),
            child: GlassWash(size: s.d(360), color: AppColors.glassWashTop),
          ),
          Positioned(
            bottom: -s.d(190),
            left: -s.d(90),
            child: GlassWash(size: s.d(340), color: AppColors.glassWashBottom),
          ),
          child,
        ],
      ),
    );
  }
}

/// دائرة ضوء ناعمة، مش عنصر تفاعلي.
class GlassWash extends StatelessWidget {
  const GlassWash({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0, 0.66],
          ),
        ),
      ),
    );
  }
}

/// هيدر الحسابي فوق نفس التدرّج: سهم رجوع يمين + العنوان، من غير خط فاصل.
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
  });

  final String title;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Scaffold(
      backgroundColor: AppColors.glassPageTop,
      body: GlassPage(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                    s.d(4), s.d(6), s.d(AppSpace.glassPadH), s.d(2)),
                child: Row(
                  children: [
                    SizedBox(
                      width: s.d(40),
                      height: s.d(40),
                      child: InkWell(
                        borderRadius: s.radius(20),
                        onTap: () => Navigator.maybePop(context),
                        child: Center(
                          child: AppGlyph.lucide(AppGlyphs.back)
                              .build(size: s.d(22), color: AppColors.primary),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(title, style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading)),
                    ),
                  ],
                ),
              ),
              Expanded(child: child),
              if (bottom != null) SafeArea(top: false, child: bottom!),
            ],
          ),
        ),
      ),
    );
  }
}
/// الكارت البطل: تدرّج دافي، حافة بيضاء، ظل عايم، وهالة ضوء أعلى اليمين.
class GlassHero extends StatelessWidget {
  const GlassHero({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: s.radius(AppRadius.glassHero),
        border: Border.all(color: AppColors.glassHeroBorder),
        boxShadow: AppShadow.glassHero,
      ),
      child: ClipRRect(
        borderRadius: s.radius(AppRadius.glassHero),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(0.92, -1),
                    end: Alignment(-0.92, 1),
                    colors: [
                      AppColors.glassHeroTop,
                      AppColors.glassHeroMid1,
                      AppColors.glassHeroMid2,
                      AppColors.glassHeroBottom,
                    ],
                    stops: [0, 0.34, 0.66, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -s.d(150),
              right: -s.d(70),
              child: GlassWash(size: s.d(300), color: AppColors.glassHeroGlow),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                  s.d(22), s.d(22), s.d(22), s.d(20)),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// الكارت الزجاجي: أبيض شفاف، حافة بيضاء، ظل ناعم.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = AppRadius.glassCard,
    this.fill = AppColors.glassCard,
    this.border = AppColors.glassBorder,
    this.shadows = AppShadow.glassCard,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color fill;
  final Color border;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Container(
      width: double.infinity,
      padding: padding ??
          EdgeInsetsDirectional.symmetric(
            horizontal: s.d(AppSpace.glassPadH),
            vertical: s.d(4),
          ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: s.radius(radius),
        border: Border.all(color: border),
        boxShadow: shadows,
      ),
      child: child,
    );
  }
}

/// مربع أيقونة ٤٦ بنقشة كريمي.
class GlassIconSquare extends StatelessWidget {
  const GlassIconSquare({
    super.key,
    required this.glyph,
    this.size = AppSize.glassIconSquare,
  });

  final AppGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Container(
      width: s.d(size),
      height: s.d(size),
      decoration: BoxDecoration(
        color: AppColors.glassIconFill,
        borderRadius: s.radius(AppRadius.glassIconSquare),
      ),
      child: glyph.build(
        size: s.d(AppIconSize.xl),
        color: AppColors.glassIconStroke,
      ),
    );
  }
}

/// شيب صغير: حشوة بيضاء شفافة وخط برتقالي باهت.
class GlassChip extends StatelessWidget {
  const GlassChip({super.key, required this.label, this.tone = AppColors.glassWarm});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: s.d(11), vertical: s.d(4)),
      decoration: BoxDecoration(
        color: AppColors.glassChipFill,
        borderRadius: s.radius(AppRadius.glassPill),
        border: Border.all(color: AppColors.glassChipLine),
      ),
      child: Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.glassWarm).copyWith(color: tone)),
    );
  }
}

/// زرار سريع: مربع ٥٨ بحواف ٢٠ وتحته ليبيل.
class GlassQuickAction extends StatelessWidget {
  const GlassQuickAction({
    super.key,
    required this.glyph,
    required this.label,
    this.onTap,
  });

  final AppGlyph glyph;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    return Expanded(
      child: Column(
        children: [
          Material(
            color: AppColors.glassCardSoft,
            borderRadius: s.radius(AppRadius.glassQuick),
            child: InkWell(
              borderRadius: s.radius(AppRadius.glassQuick),
              onTap: onTap,
              child: Container(
                height: s.d(AppSize.glassQuick),
                decoration: BoxDecoration(
                  borderRadius: s.radius(AppRadius.glassQuick),
                  border: Border.all(color: AppColors.glassBorder),
                  boxShadow: AppShadow.glassQuick,
                ),
                child: glyph.build(
                  size: s.d(23),
                  color: AppColors.glassIconStroke,
                ),
              ),
            ),
          ),
          SizedBox(height: s.d(9)),
          Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.glassQuickLabel)),
        ],
      ),
    );
  }
}

/// عنوان قسم: «طلباتي» على اليمين ولينك على الشمال.
class GlassSectionHeader extends StatelessWidget {
  const GlassSectionHeader({
    super.key,
    required this.title,
    this.link,
    this.onLink,
  });

  final String title;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: s.d(4)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: text.sectionTitle.copyWith(color: AppColors.heading)),
          if (link != null)
            GestureDetector(
              onTap: onLink,
              child: Text(link!, style: text.button.copyWith(color: AppColors.glassLink)),
            ),
        ],
      ),
    );
  }
}

/// شريط الأرقام الأخير: قيمة وليبل، مفصولين بخط رفيع.
class GlassStatStrip extends StatelessWidget {
  const GlassStatStrip({super.key, required this.items});

  final List<({String value, String label})> items;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(vertical: s.d(16)),
      decoration: BoxDecoration(
        color: AppColors.glassCardSoft.withValues(alpha: 0.65),
        borderRadius: s.radius(22),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: const [
          BoxShadow(
              color: AppColors.glassShadow,
              blurRadius: 30,
              spreadRadius: -12,
              offset: Offset(0, 14)),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(width: 1, height: s.d(26), color: AppColors.glassLine),
            Expanded(
              child: Column(
                children: [
                  Text(items[i].value, style: text.sectionTitle.copyWith(color: AppColors.primary)),
                  SizedBox(height: s.d(4)),
                  Text(items[i].label, style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.glassFaint)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// شريط تقدّم رفيع. بيمتلي من اليمين لليسار في RTL.
class ThinBar extends StatelessWidget {
  const ThinBar({
    super.key,
    required this.value,
    this.color,
    this.gradient,
    this.height = AppSize.glassBar,
    this.track = AppColors.glassTrack,
  });

  final double value;
  final Color? color;
  final Gradient? gradient;
  final double height;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final radius = s.radius(AppRadius.glassPill);
    return Container(
      height: s.d(height),
      decoration: BoxDecoration(color: track, borderRadius: radius),
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            gradient: gradient,
            borderRadius: radius,
          ),
        ),
      ),
    );
  }
}

/// زرار Pill مليان أو مفرّغ، بنفس مقاس الاتنين.
class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
    super.key,
    required this.label,
    required this.glyph,
    this.onPressed,
    this.filled = true,
    this.busy = false,
  });

  final String label;
  final AppGlyph glyph;
  final VoidCallback? onPressed;
  final bool filled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final radius = s.radius(AppRadius.glassPill);
    final ink = filled ? AppColors.glassButtonInk : AppColors.primary;
    return Expanded(
      child: SizedBox(
        height: s.d(AppSize.glassButton),
        child: Material(
          color: filled ? AppColors.primary : AppColors.glassButtonFill,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: busy ? null : onPressed,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: filled
                    ? null
                    : Border.all(color: AppColors.glassButtonLine, width: s.d(1.4)),
                boxShadow: filled ? AppShadow.glassButton : null,
              ),
              child: Center(
                child: busy
                    ? SizedBox(
                        width: s.d(18),
                        height: s.d(18),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(ink),
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          glyph.build(size: s.d(18), color: ink),
                          SizedBox(width: s.d(8)),
                          Text(label, style: AppText.of(context).button.copyWith(color: AppColors.glassButtonInk).copyWith(color: ink)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «٦٠٪»
String percentAr(double ratio) =>
    '${toArabicDigits((ratio.clamp(0.0, 1.0) * 100).round().toString())}٪';
