import 'package:flutter/material.dart';
import '../core/kit/app_icons.dart';
import '../core/theme/theme.dart';

/// Inline message block: info, warning or error.
enum AppBannerTone { info, warning, danger }

class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.tone = AppBannerTone.info,
    this.icon,
    this.iconPaths,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final AppBannerTone tone;
  final IconData? icon;

  /// SVG path set from `OmranIcons`. Takes precedence over [icon] when set.
  final String? iconPaths;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    switch (tone) {
      case AppBannerTone.warning:
        bg = AppColors.warmBg;
        fg = AppColors.warm;
        border = AppColors.warmBorder;
      case AppBannerTone.danger:
        bg = AppColors.dangerBg;
        fg = AppColors.danger;
        border = AppColors.dangerBorder;
      case AppBannerTone.info:
        bg = AppColors.chip;
        fg = AppColors.ink2;
        border = AppColors.inputBorder;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.banner),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          if (iconPaths != null || icon != null) ...[
            if (iconPaths != null)
              AppIcon(iconPaths!, size: 15, color: fg)
            else
              Icon(icon, size: 15, color: fg),
            const SizedBox(width: 7),
          ],
          Expanded(child: Text(message, style: AppType.of(context).caption.copyWith(color: fg))),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.x2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(actionLabel!, style: AppType.of(context).label.copyWith(color: fg)),
            ),
        ],
      ),
    );
  }
}
