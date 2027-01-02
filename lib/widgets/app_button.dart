import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// Primary action. Height 48, radius 16, walnut fill.
/// Use exactly one per screen footer.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.button,
      width: expand ? double.infinity : null,
      child: Material(
        color: _enabled ? AppColors.primary : AppColors.chip,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: _enabled ? onPressed : null,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.onAccent),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: AppIconSize.base, color: _enabled ? AppColors.onAccent : AppColors.ink3),
                        const SizedBox(width: AppSpace.x2),
                      ],
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: AppText.of(context).button.copyWith(
                              color:
                                  _enabled ? AppColors.onAccent : AppColors.ink3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Secondary action. Height 48, radius 16, white with a 1.5 border.
class AppButtonSecondary extends StatelessWidget {
  const AppButtonSecondary({super.key, required this.label, this.onPressed, this.icon, this.expand = true});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.button,
      width: expand ? double.infinity : null,
      child: Material(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.inputBorder, width: 1.5),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 17, color: AppColors.ink),
                    const SizedBox(width: AppSpace.x2),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: AppText.of(context).button.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Footer with the primary and optional secondary action, 48 + 10 gap.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key, required this.primary, this.secondary});

  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(AppSpace.screenPadding, AppSpace.x2, AppSpace.screenPadding, AppSpace.x4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          primary,
          if (secondary != null) ...[const SizedBox(height: AppSpace.blockGap), secondary!],
        ],
      ),
    );
  }
}
