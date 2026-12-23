import 'package:flutter/material.dart';

import '../core/theme/theme.dart';

/// الكارت الأبيض على الأرضية الكريمية — واحد للتنفيذ والدفعات والمرحلة.
///
/// حواف كبيرة، حشو سخي، وظل خفيف جدًا بدل الحدود. مفيش خطوط فاصلة جوّاه:
/// المسافة هي اللي بتفصل السطور.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  static const double radius = 24;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardLift,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: card,
    );
  }
}

/// عنوان جوه الكارت: ١٩/٧٠٠، وتحته سطر صغير رمادي لو فيه.
class CardHead extends StatelessWidget {
  const CardHead({super.key, required this.title, this.sub, this.trailing});

  final String title;
  final String? sub;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.pageTitle.copyWith(color: AppColors.heading)),
              if (sub != null && sub!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpace.s2),
                Text(
                  sub!.trim(),
                  style: text.label.copyWith(
                    color: AppColors.faint,
                    height: 1.7,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpace.s8),
          trailing!,
        ],
      ],
    );
  }
}

/// ليبيل صغير رمادي فوق قيمة كبيرة.
class SheetLabel extends StatelessWidget {
  const SheetLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.of(
        context,
      ).caption.copyWith(color: color ?? AppColors.muted),
    );
  }
}

/// سطر على الشبكة: الليبل على اليمين والقيمة على الشمال، على خط أساس واحد.
class SheetRow extends StatelessWidget {
  const SheetRow({
    super.key,
    required this.label,
    required this.value,
    this.labelStyle,
    this.valueStyle,
    this.valueColor,
    this.onTap,
    this.trailing,
  });

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final Color? valueColor;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              label,
              style:
                  labelStyle ??
                  text.bodyLarge.copyWith(color: AppColors.body),
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          if (trailing != null) ...[trailing!, const SizedBox(width: AppSpace.s6)],
          Text(
            value,
            textAlign: TextAlign.start,
            style:
                valueStyle ??
                text.label.copyWith(color: valueColor ?? AppColors.faint),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.row),
      child: row,
    );
  }
}

/// شريط رفيع: مسار فاتح وجزء ممتلئ بلون العلامة.
class ThinBar extends StatelessWidget {
  const ThinBar({
    super.key,
    required this.value,
    this.height = 6,
    this.fillKey,
  });

  /// من ٠ لـ١.
  final double value;
  final double height;

  /// مفتاح الجزء الممتلئ — التستات بتقيس عرضه.
  final Key? fillKey;

  static const double _minFill = 18;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final track = constraints.maxWidth;
        final fill = (track * value.clamp(0.0, 1.0)).clamp(
          track < _minFill ? track : _minFill,
          track,
        );
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.barTrack,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: fill,
                child: DecoratedBox(
                  key: fillKey,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
