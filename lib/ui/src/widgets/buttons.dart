import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

enum OmranButtonStyle { primary, bright, outline, text }

/// Omran button. Min height 48dp tap target per spec.
class OmranButton extends StatelessWidget {
  const OmranButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = OmranButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final OmranButtonStyle style;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: OmranSpace.x2),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final button = switch (style) {
      OmranButtonStyle.primary => _Filled(
        color: OmranColors.buttonBrown,
        foreground: OmranColors.white,
        onPressed: isLoading ? null : onPressed,
        child: child,
      ),
      OmranButtonStyle.bright => _Filled(
        color: OmranColors.accentGold,
        foreground: const Color(0xFF3B2616),
        onPressed: isLoading ? null : onPressed,
        child: child,
      ),
      OmranButtonStyle.outline => OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: OmranColors.textBrown,
          side: const BorderSide(color: OmranColors.buttonBrown),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(OmranRadius.button),
          ),
        ),
        child: child,
      ),
      OmranButtonStyle.text => TextButton(
        onPressed: isLoading ? null : onPressed,
        style: TextButton.styleFrom(
          foregroundColor: OmranColors.textBrown,
          minimumSize: const Size(0, 48),
        ),
        child: child,
      ),
    };

    return SizedBox(width: expand ? double.infinity : null, child: button);
  }
}

class _Filled extends StatelessWidget {
  const _Filled({
    required this.color,
    required this.foreground,
    required this.onPressed,
    required this.child,
  });

  final Color color;
  final Color foreground;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: foreground,
        minimumSize: const Size(0, 48),
        textStyle: OmranText.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OmranRadius.button),
        ),
      ),
      child: child,
    );
  }
}
