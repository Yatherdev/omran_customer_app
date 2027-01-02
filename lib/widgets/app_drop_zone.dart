import 'package:flutter/material.dart';
import 'app_icons.dart';
import '../core/theme/theme.dart';
import 'dashed_border.dart';

/// Dashed upload area. 1.5px dashed #C9BEB2, radius 16, fill #FCFBF9,
/// padding 16/12, centred column with a 7px gap.
/// The border is drawn with a painter because Flutter has no dashed Border.
class AppDropZone extends StatelessWidget {
  const AppDropZone({
    super.key,
    required this.label,
    required this.hint,
    this.iconPaths = OmranIcons.upload,
    this.onTap,
  });

  final String label;
  final String hint;

  /// SVG path set from `OmranIcons`.
  final String iconPaths;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const DashedBorderPainter(
        color: AppColors.dashed,
        radius: AppRadius.card,
        strokeWidth: 1.5,
        dash: 6,
        gap: 4,
      ),
      child: Material(
        color: AppColors.paperAlt,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s16),
            child: Column(
              children: [
                AppIcon(iconPaths, size: AppIconSize.xl),
                const SizedBox(height: AppSpace.s7),
                Text(label, style: AppText.of(context).body.copyWith(color: AppColors.body), textAlign: TextAlign.center),
                const SizedBox(height: AppSpace.s2),
                Text(hint, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
