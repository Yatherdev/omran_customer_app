import 'package:flutter/material.dart';
import '../core/kit/app_icons.dart';
import '../core/theme/theme.dart';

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
      painter: _DashedBorderPainter(
        color: AppColors.dashed,
        radius: AppRadius.card,
        strokeWidth: 1.5,
      ),
      child: Material(
        color: AppColors.paperAlt,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Column(
              children: [
                AppIcon(iconPaths, size: 22),
                const SizedBox(height: 7),
                Text(label, style: AppType.of(context).dropLabel, textAlign: TextAlign.center),
                const SizedBox(height: 2),
                Text(hint, style: AppType.of(context).tiny.copyWith(color: AppColors.ink2), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius, required this.strokeWidth});

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth, size.height - strokeWidth),
      Radius.circular(radius),
    );
    const dash = 6.0;
    const gap = 4.0;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dash;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0.0, metric.length)),
          paint,
        );
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius || old.strokeWidth != strokeWidth;
}
