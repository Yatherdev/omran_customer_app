import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

enum AppButtonStyle { primary, bright, outline, text }

/// Omran button. Min height 48dp tap target per spec.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonStyle style;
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
                const SizedBox(width: AppSpacing.x2),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final button = switch (style) {
      AppButtonStyle.primary => _Filled(
        color: AppColors.buttonBrown,
        foreground: AppColors.white,
        onPressed: isLoading ? null : onPressed,
        child: child,
      ),
      AppButtonStyle.bright => _Filled(
        color: AppColors.accentGold,
        foreground: const Color(0xFF3B2616),
        onPressed: isLoading ? null : onPressed,
        child: child,
      ),
      AppButtonStyle.outline => OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textBrown,
          side: const BorderSide(color: AppColors.buttonBrown),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
        child: child,
      ),
      AppButtonStyle.text => TextButton(
        onPressed: isLoading ? null : onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textBrown,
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
        textStyle: AppText.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
      child: child,
    );
  }
}
