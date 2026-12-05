import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Omran app bar: back chevron on the right in RTL (handled by
/// Directionality), centered title, optional overflow actions.
class OmranAppBar extends StatelessWidget implements PreferredSizeWidget {
  const OmranAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions = const [],
    this.bottom,
  });

  final String? title;
  final Widget? leading;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title == null ? null : Text(title!),
      leading: leading,
      actions: actions,
      bottom: bottom,
      automaticallyImplyLeading: leading != null,
    );
  }
}

/// Card with the soft warm shadow from the spec.
class OmranCard extends StatelessWidget {
  const OmranCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(OmranSpace.x4),
    this.onTap,
    this.color = OmranColors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(OmranRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OmranRadius.card),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OmranRadius.card),
            boxShadow: const [
              BoxShadow(
                color: OmranColors.cardShadow,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Small rounded chip used for statuses, filters and tags.
class OmranChip extends StatelessWidget {
  const OmranChip({
    super.key,
    required this.label,
    this.backgroundColor = OmranColors.softChip,
    this.textColor = OmranColors.textBrown,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OmranSpace.x3,
        vertical: OmranSpace.x1,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(OmranRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: OmranText.tiny.copyWith(
              color: textColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
