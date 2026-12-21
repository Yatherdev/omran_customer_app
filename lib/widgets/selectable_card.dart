import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// الهيكل المشترك لكارت اختيار: خلفية وحواف حسب الحالة، ونقرة على الكارت كله.
/// المحتوى والحشو بيختلفوا من كارت لكارت، فبيجوا من برّه.
class SelectableCard extends StatelessWidget {
  const SelectableCard({
    super.key,
    required this.selected,
    required this.padding,
    required this.child,
    this.onTap,
  });

  final bool selected;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accentSoft : AppColors.paper,
      borderRadius: BorderRadius.circular(AppRadius.noteCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.noteCard),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.noteCard),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.inputBorder,
              width: 1.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
