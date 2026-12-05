import 'package:flutter/material.dart';

import '../tokens/colors.dart';

/// Omran app icon: warm rounded tile with bold concentric growth rings.
/// Mirrors docs/design/assets/omran_app_icon.svg (corner radius 230/1000,
/// gradient #9A6A40 to #B98547, cream and gold rings).
class OmranAppIcon extends StatelessWidget {
  const OmranAppIcon({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _AppIconPainter()),
    );
  }
}

class _AppIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.width * 0.23);
    final tile = RRect.fromRectAndRadius(rect, radius);

    canvas.drawRRect(
      tile,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF9A6A40), Color(0xFFB98547)],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipRRect(tile);

    final center = size.center(Offset.zero);
    final maxRadius = size.width * 0.46;

    // Concentric growth rings: alternating cream and gold strokes.
    const ringCount = 7;
    for (var i = ringCount; i >= 1; i--) {
      final r = maxRadius * i / ringCount;
      final isGold = i.isEven;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = isGold ? const Color(0xFFF6D9A0) : OmranColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * (isGold ? 0.045 : 0.02),
      );
    }

    // Filled centre.
    canvas.drawCircle(
      center,
      size.width * 0.07,
      Paint()..color = OmranColors.white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AppIconPainter oldDelegate) => false;
}
