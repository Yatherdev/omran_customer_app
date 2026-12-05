import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';

/// The Omran wordmark: «عمران» in Noto Kufi Arabic Black where the dot of the
/// final ن is drawn as tree rings (thick outer gold ring, thin inner ring,
/// filled centre). See docs/adr/003-logo-flutter-widgets.md.
///
/// Rules from the spec (PDF p4): never redraw the rings, never move the dot,
/// never re-letter the word. Light variant for photos/dark surfaces.
class OmranWordmark extends StatelessWidget {
  const OmranWordmark({
    super.key,
    this.fontSize = 34,
    this.color = OmranColors.textBrown,
    this.ringColor = OmranColors.accentGold,
    this.centerColor = OmranColors.accentGold,
    this.backgroundColor = OmranColors.background,
    this.showEndorsement = true,
    this.endorsement = 'من وود للأثاث والتصنيع',
  });

  final double fontSize;
  final Color color;
  final Color ringColor;
  final Color centerColor;

  /// Color painted under the rings to hide the original glyph dot.
  /// Pass the surface color when the wordmark sits on a photo or dark tile.
  final Color backgroundColor;
  final bool showEndorsement;
  final String endorsement;

  @override
  Widget build(BuildContext context) {
    final style = OmranText.brandDisplay.copyWith(
      fontSize: fontSize,
      color: color,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _WordmarkText(style: style, wordmark: this),
        if (showEndorsement) ...[
          const SizedBox(height: 6),
          Container(
            width: fontSize * 1.6,
            height: 1,
            color: OmranColors.oak300,
          ),
          const SizedBox(height: 6),
          Text(
            endorsement,
            style: OmranText.caption.copyWith(fontSize: fontSize * 0.36),
          ),
        ],
      ],
    );
  }
}

class _WordmarkText extends StatelessWidget {
  const _WordmarkText({required this.style, required this.wordmark});

  final TextStyle style;
  final OmranWordmark wordmark;

  static const String _word = 'عمران';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: _word, style: style),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
        )..layout(maxWidth: constraints.maxWidth);

        final size = painter.size;
        // Locate the final logical char (ن) to place the ring dot.
        final boxes = painter.getBoxesForSelection(
          const TextSelection(baseOffset: 4, extentOffset: 5),
        );

        Offset? dotCenter;
        if (boxes.isNotEmpty) {
          final rect = boxes.first.toRect();
          dotCenter = Offset(rect.center.dx, rect.top + rect.height * 0.22);
        }

        return SizedBox(
          width: size.width,
          height: size.height,
          child: CustomPaint(
            painter: _WordmarkPainter(
              word: _word,
              style: style,
              dotCenter: dotCenter,
              ringColor: wordmark.ringColor,
              centerColor: wordmark.centerColor,
              patchColor: wordmark.backgroundColor,
              fontSize: wordmark.fontSize,
            ),
          ),
        );
      },
    );
  }
}

class _WordmarkPainter extends CustomPainter {
  _WordmarkPainter({
    required this.word,
    required this.style,
    required this.dotCenter,
    required this.ringColor,
    required this.centerColor,
    required this.patchColor,
    required this.fontSize,
  });

  final String word;
  final TextStyle style;
  final Offset? dotCenter;
  final Color ringColor;
  final Color centerColor;
  final Color patchColor;
  final double fontSize;

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.width);

    textPainter.paint(canvas, Offset.zero);

    final center = dotCenter;
    if (center == null) return;

    // Ring cluster sized relative to the glyph, roughly where the dot sits.
    final outerRadius = fontSize * 0.17;
    final patchRadius = outerRadius * 1.25;

    // Hide the original glyph dot.
    canvas.drawCircle(center, patchRadius, Paint()..color = patchColor);

    // Thick outer gold ring.
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerRadius * 0.42,
    );
    // Thin inner ring.
    canvas.drawCircle(
      center,
      outerRadius * 0.62,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerRadius * 0.14,
    );
    // Filled centre.
    canvas.drawCircle(center, outerRadius * 0.34, Paint()..color = centerColor);
  }

  @override
  bool shouldRepaint(_WordmarkPainter oldDelegate) =>
      oldDelegate.word != word ||
      oldDelegate.style != style ||
      oldDelegate.dotCenter != dotCenter ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.centerColor != centerColor ||
      oldDelegate.patchColor != patchColor ||
      oldDelegate.fontSize != fontSize;
}
