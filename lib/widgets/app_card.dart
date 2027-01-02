import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// White card with a 1px border and 16 radius. No shadow.
/// `flat` uses the paper-alt fill; `onTap` makes the whole card tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.flat = false,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s12),
    this.onTap,
    this.borderColor,
    this.fillColor,
  });

  final Widget child;
  final bool flat;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor ?? (flat ? AppColors.paperAlt : AppColors.paper),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor ?? AppColors.inputBorder),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: onTap,
      child: content,
    );
  }
}

/// A row inside a card: label on one side, value on the other.
class AppKeyValueRow extends StatelessWidget {
  const AppKeyValueRow({super.key, required this.label, required this.value, this.valueStyle});

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.x1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: valueStyle ?? AppText.of(context).body.copyWith(color: AppColors.body),
            ),
          ),
        ],
      ),
    );
  }
}

/// 1px hairline used between rows inside a card.
class AppDivider extends StatelessWidget {
  const AppDivider({super.key, this.verticalPadding = AppSpace.x2});
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding / AppSpace.s2),
      child: const Divider(height: 1, color: AppColors.divider),
    );
  }
}
