import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// Animated splash lockup, drawn as vectors on a single canvas.
///
/// The mark assembles by motion alone: the roof draws from its apex, the
/// wordmark rises, the tile lands, the R settles and the brackets close.
/// Nothing fades in except the tagline, which is the last thing to arrive.
///
/// The first frame is the page colour only, so the native launch window only
/// needs to show the page colour. With Reduce Motion enabled the finished
/// lockup is shown immediately.
class SplashLockup extends StatefulWidget {
  const SplashLockup({
    super.key,
    required this.width,
    required this.duration,
  });

  final double width;
  final Duration duration;

  @override
  State<SplashLockup> createState() => _SplashLockupState();
}

class _SplashLockupState extends State<SplashLockup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _controller.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(widget.width, widget.width * _Art.height / _Art.width),
          painter: _LockupPainter(_controller),
        ),
      ),
    );
  }
}

class _LockupPainter extends CustomPainter {
  _LockupPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  /// Length of the choreography in milliseconds. Every segment below is
  /// written in these units, so the painter reads like the storyboard.
  static const double _timeline = 3000;

  // The storyboard.
  static const double _roofFrom = 0;
  static const double _roofTo = 750;
  static const double _lettersFrom = 333;
  static const double _lettersTo = 1167;
  static const double _tileFrom = 1167;
  static const double _tileLands = 1300;
  static const double _tileTo = 1667;
  static const double _rFrom = 1333;
  static const double _rTo = 1750;
  static const double _bracketsFrom = 2200;
  static const double _bracketsTo = 2500;
  static const double _taglineFrom = 2200;

  // Travel, in viewBox units. The lockup is 242 logical points wide over a
  // 986-unit viewBox, so one logical point is about 4.07 units: 24 units is
  // the 6 logical points these two moves travel.
  static const double _lettersRise = 24;
  static const double _rDrop = 24;
  static const double _bracketShift = 40;
  static const double _tileFall = 72;
  static const double _tileOvershoot = 0.06;

  /// The orange tile that sits behind the R glyph.
  static const Rect _tile = Rect.fromLTRB(536.8, 279.8, 681.8, 450.8);

  /// Eased progress of the segment [start]..[end] at [time].
  static double _segment(double time, double start, double end) {
    final double x = ((time - start) / (end - start)).clamp(0.0, 1.0);
    return x * x * x * (x * (x * 6 - 15) + 10);
  }

  /// Gravity: slow at the top, fastest at the bottom.
  static double _easeInCubic(double x) => x * x * x;

  /// Snaps into place and stops dead.
  static double _easeOutExpo(double x) =>
      x >= 1 ? 1 : 1 - math.pow(2, -10 * x).toDouble();

  /// Fast to visible, then settles: the tagline is already coming up on the
  /// frame the brackets arrive, so the corners never sit there alone.
  static double _easeOutCubic(double x) => 1 - math.pow(1 - x, 3).toDouble();

  /// Solid from the first frame of its own segment: it moves, it does not
  /// materialise. Nothing in this painter fades except the tagline.
  static double _shown(double time, double start) => time >= start ? 1 : 0;

  static Paint _fill(Color color, double opacity) =>
      Paint()..color = color.withValues(alpha: opacity);

  static void _draw(
    Canvas canvas,
    Path path,
    Color color,
    double opacity, [
    Offset offset = Offset.zero,
  ]) {
    if (opacity <= 0) return;
    canvas
      ..save()
      ..translate(offset.dx, offset.dy)
      ..drawPath(path, _fill(color, opacity))
      ..restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double time = animation.value * _timeline;
    final double zoom = 0.97 + 0.03 * _segment(time, 0, _timeline);
    final double scale = size.width / _Art.width;

    // Map the artwork's viewBox onto the widget, zooming about its centre.
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale * zoom)
      ..translate(-_Art.centre.dx, -_Art.centre.dy);

    _paintRoof(canvas, _segment(time, _roofFrom, _roofTo));

    // m, a, o and n arrive as one block: one timing, one distance, no fade.
    final double letters = _segment(time, _lettersFrom, _lettersTo);
    final Offset rise = Offset(0, _lettersRise * (1 - letters));
    final double lettersShown = _shown(time, _lettersFrom);
    _draw(canvas, _Art.m, _Art.ink, lettersShown, rise);
    _draw(canvas, _Art.a, _Art.ink, lettersShown, rise);
    _draw(canvas, _Art.o, _Art.ink, lettersShown, rise);
    _draw(canvas, _Art.n, _Art.ink, lettersShown, rise);

    _paintTile(canvas, time);

    final double r = _segment(time, _rFrom, _rTo);
    _draw(canvas, _Art.r, AppColors.white, _shown(time, _rFrom),
        Offset(0, _rDrop * (1 - r)));

    final double brackets = _easeOutExpo(
      ((time - _bracketsFrom) / (_bracketsTo - _bracketsFrom)).clamp(0.0, 1.0),
    );
    final double shift = _bracketShift * (1 - brackets);
    final double bracketsShown = _shown(time, _bracketsFrom);
    _draw(canvas, _Art.leftBracket, _Art.ink, bracketsShown, Offset(shift, 0));
    _draw(canvas, _Art.rightBracket, _Art.ink, bracketsShown, Offset(-shift, 0));

    final double tagline = _easeOutCubic(
      ((time - _taglineFrom) / (_timeline - _taglineFrom)).clamp(0.0, 1.0),
    );
    for (final Path glyph in _Art.tagline) {
      _draw(canvas, glyph, _Art.ink, tagline);
    }

    canvas.restore();
  }

  /// The roof grows from its apex towards both eaves.
  void _paintRoof(Canvas canvas, double progress) {
    if (progress <= 0) return;
    final double dx = 452 * progress;
    final double dy = 106 * progress;
    final Path roof = Path()
      ..moveTo(600 - dx, 171 + dy)
      ..lineTo(600, 171)
      ..lineTo(600 + dx, 171 + dy);
    canvas.drawPath(
      roof,
      _fill(_Art.ink, 1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// The orange tile falls from above, lands, overshoots and settles.
  void _paintTile(Canvas canvas, double time) {
    if (time < _tileFrom) return;
    final double fall = _easeInCubic(
      ((time - _tileFrom) / (_tileLands - _tileFrom)).clamp(0.0, 1.0),
    );
    // One bump: 1.0 on landing, 1.06 halfway through the settle, 1.0 at rest.
    final double bump = math.sin(math.pi * _segment(time, _tileLands, _tileTo));
    final double tileScale = 1 + _tileOvershoot * bump;
    final double dy = -_tileFall * (1 - fall);

    canvas
      ..save()
      ..translate(_tile.center.dx, _tile.center.dy + dy)
      ..scale(tileScale)
      ..translate(-_tile.center.dx, -_tile.center.dy)
      ..drawRect(_tile, Paint()..color = AppColors.brandOrange)
      ..restore();
  }

  @override
  bool shouldRepaint(_LockupPainter oldDelegate) =>
      oldDelegate.animation != animation;
}

/// Artwork in viewBox coordinates (107 130 986 426), generated from the
/// approved SVG files. Do not edit by hand.
abstract final class _Art {
  static const double width = 986;
  static const double height = 426;
  static const Offset centre = Offset(600, 343);
  static const Color ink = AppColors.brandInk;

  static final Path leftBracket = Path()
    ..moveTo(140, 476)
    ..lineTo(164, 476)
    ..lineTo(164, 502)
    ..lineTo(220, 502)
    ..lineTo(220, 526)
    ..lineTo(140, 526)
    ..close();
  static final Path rightBracket = Path()
    ..moveTo(1060, 476)
    ..lineTo(1036, 476)
    ..lineTo(1036, 502)
    ..lineTo(980, 502)
    ..lineTo(980, 526)
    ..lineTo(1060, 526)
    ..close();
  static final Path o = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(185, 301)
    ..lineTo(261, 301)
    ..lineTo(291, 331)
    ..lineTo(291, 399)
    ..lineTo(261, 429)
    ..lineTo(185, 429)
    ..lineTo(155, 399)
    ..lineTo(155, 331)
    ..close()
    ..moveTo(196.7, 327)
    ..lineTo(249.3, 327)
    ..lineTo(265, 342.7)
    ..lineTo(265, 387.3)
    ..lineTo(249.3, 403)
    ..lineTo(196.7, 403)
    ..lineTo(181, 387.3)
    ..lineTo(181, 342.7)
    ..close();
  static final Path m = Path()
    ..moveTo(489.52, 301.55)
    ..lineTo(489.52, 429)
    ..lineTo(463.96, 429)
    ..lineTo(463.96, 346.1)
    ..lineTo(429.81, 429)
    ..lineTo(410.45, 429)
    ..lineTo(376.13, 346.1)
    ..lineTo(376.13, 429)
    ..lineTo(350.56, 429)
    ..lineTo(350.56, 301.55)
    ..lineTo(379.6, 301.55)
    ..lineTo(420.13, 396.32)
    ..lineTo(460.67, 301.55)
    ..close();
  static final Path a = Path()
    ..moveTo(803.84, 404.71)
    ..lineTo(753.08, 404.71)
    ..lineTo(744.68, 429)
    ..lineTo(717.84, 429)
    ..lineTo(763.67, 301.37)
    ..lineTo(793.43, 301.37)
    ..lineTo(839.26, 429)
    ..lineTo(812.24, 429)
    ..close()
    ..moveTo(796.9, 384.26)
    ..lineTo(778.46, 330.95)
    ..lineTo(760.02, 384.26)
    ..close();
  static final Path n = Path()
    ..moveTo(1012.4, 429)
    ..lineTo(986.84, 429)
    ..lineTo(928.95, 341.54)
    ..lineTo(928.95, 429)
    ..lineTo(903.39, 429)
    ..lineTo(903.39, 301.37)
    ..lineTo(928.95, 301.37)
    ..lineTo(986.84, 389.01)
    ..lineTo(986.84, 301.37)
    ..lineTo(1012.4, 301.37)
    ..close();
  static final Path r = Path()
    ..moveTo(627.42, 429)
    ..lineTo(599.3, 379.33)
    ..lineTo(587.24, 379.33)
    ..lineTo(587.24, 429)
    ..lineTo(561.68, 429)
    ..lineTo(561.68, 301.55)
    ..lineTo(609.52, 301.55)
    ..quadraticBezierTo(624.31, 301.55, 634.72, 306.75)
    ..quadraticBezierTo(645.13, 311.96, 650.33, 320.81)
    ..quadraticBezierTo(655.53, 329.67, 655.53, 340.62)
    ..quadraticBezierTo(655.53, 353.22, 648.23, 363.36)
    ..quadraticBezierTo(640.93, 373.49, 626.5, 377.33)
    ..lineTo(657, 429)
    ..close()
    ..moveTo(587.24, 360.16)
    ..lineTo(608.61, 360.16)
    ..quadraticBezierTo(619.02, 360.16, 624.13, 355.14)
    ..quadraticBezierTo(629.24, 350.12, 629.24, 341.17)
    ..quadraticBezierTo(629.24, 332.41, 624.13, 327.57)
    ..quadraticBezierTo(619.02, 322.73, 608.61, 322.73)
    ..lineTo(587.24, 322.73)
    ..close();
  static final List<Path> tagline = <Path>[
    Path()
      ..moveTo(241.3, 506.81)
      ..lineTo(241.3, 509.63)
      ..lineTo(235.42, 509.63)
      ..lineTo(235.42, 512.67)
      ..lineTo(239.82, 512.67)
      ..lineTo(239.82, 515.41)
      ..lineTo(235.42, 515.41)
      ..lineTo(235.42, 521.25)
      ..lineTo(231.9, 521.25)
      ..lineTo(231.9, 506.81)
      ..close(),
    Path()
      ..moveTo(263.06, 506.81)
      ..lineTo(263.06, 515.45)
      ..quadraticBezierTo(263.06, 516.75, 263.69, 517.45)
      ..quadraticBezierTo(264.33, 518.14, 265.57, 518.14)
      ..quadraticBezierTo(266.8, 518.14, 267.46, 517.45)
      ..quadraticBezierTo(268.12, 516.75, 268.12, 515.45)
      ..lineTo(268.12, 506.81)
      ..lineTo(271.63, 506.81)
      ..lineTo(271.63, 515.43)
      ..quadraticBezierTo(271.63, 517.36, 270.81, 518.7)
      ..quadraticBezierTo(269.99, 520.04, 268.6, 520.72)
      ..quadraticBezierTo(267.21, 521.39, 265.5, 521.39)
      ..quadraticBezierTo(263.8, 521.39, 262.45, 520.73)
      ..quadraticBezierTo(261.1, 520.06, 260.32, 518.71)
      ..quadraticBezierTo(259.54, 517.36, 259.54, 515.43)
      ..lineTo(259.54, 506.81)
      ..close(),
    Path()
      ..moveTo(297.91, 521.25)
      ..lineTo(294.91, 515.8)
      ..lineTo(294.07, 515.8)
      ..lineTo(294.07, 521.25)
      ..lineTo(290.55, 521.25)
      ..lineTo(290.55, 506.81)
      ..lineTo(296.45, 506.81)
      ..quadraticBezierTo(298.16, 506.81, 299.36, 507.41)
      ..quadraticBezierTo(300.57, 508, 301.16, 509.04)
      ..quadraticBezierTo(301.76, 510.08, 301.76, 511.36)
      ..quadraticBezierTo(301.76, 512.8, 300.95, 513.93)
      ..quadraticBezierTo(300.14, 515.06, 298.55, 515.53)
      ..lineTo(301.88, 521.25)
      ..close()
      ..moveTo(294.07, 513.31)
      ..lineTo(296.25, 513.31)
      ..quadraticBezierTo(297.21, 513.31, 297.7, 512.84)
      ..quadraticBezierTo(298.18, 512.36, 298.18, 511.5)
      ..quadraticBezierTo(298.18, 510.68, 297.7, 510.21)
      ..quadraticBezierTo(297.21, 509.73, 296.25, 509.73)
      ..lineTo(294.07, 509.73)
      ..close(),
    Path()
      ..moveTo(333.33, 521.25)
      ..lineTo(329.81, 521.25)
      ..lineTo(323.93, 512.34)
      ..lineTo(323.93, 521.25)
      ..lineTo(320.41, 521.25)
      ..lineTo(320.41, 506.81)
      ..lineTo(323.93, 506.81)
      ..lineTo(329.81, 515.76)
      ..lineTo(329.81, 506.81)
      ..lineTo(333.33, 506.81)
      ..close(),
    Path()
      ..moveTo(355.84, 506.81)
      ..lineTo(355.84, 521.25)
      ..lineTo(352.33, 521.25)
      ..lineTo(352.33, 506.81)
      ..close(),
    Path()
      ..moveTo(385.23, 506.81)
      ..lineTo(385.23, 509.63)
      ..lineTo(381.41, 509.63)
      ..lineTo(381.41, 521.25)
      ..lineTo(377.89, 521.25)
      ..lineTo(377.89, 509.63)
      ..lineTo(374.06, 509.63)
      ..lineTo(374.06, 506.81)
      ..close(),
    Path()
      ..moveTo(406.91, 506.81)
      ..lineTo(406.91, 515.45)
      ..quadraticBezierTo(406.91, 516.75, 407.54, 517.45)
      ..quadraticBezierTo(408.18, 518.14, 409.42, 518.14)
      ..quadraticBezierTo(410.65, 518.14, 411.31, 517.45)
      ..quadraticBezierTo(411.97, 516.75, 411.97, 515.45)
      ..lineTo(411.97, 506.81)
      ..lineTo(415.48, 506.81)
      ..lineTo(415.48, 515.43)
      ..quadraticBezierTo(415.48, 517.36, 414.66, 518.7)
      ..quadraticBezierTo(413.84, 520.04, 412.45, 520.72)
      ..quadraticBezierTo(411.06, 521.39, 409.35, 521.39)
      ..quadraticBezierTo(407.65, 521.39, 406.3, 520.73)
      ..quadraticBezierTo(404.95, 520.06, 404.17, 518.71)
      ..quadraticBezierTo(403.39, 517.36, 403.39, 515.43)
      ..lineTo(403.39, 506.81)
      ..close(),
    Path()
      ..moveTo(441.76, 521.25)
      ..lineTo(438.76, 515.8)
      ..lineTo(437.92, 515.8)
      ..lineTo(437.92, 521.25)
      ..lineTo(434.4, 521.25)
      ..lineTo(434.4, 506.81)
      ..lineTo(440.3, 506.81)
      ..quadraticBezierTo(442.01, 506.81, 443.21, 507.41)
      ..quadraticBezierTo(444.42, 508, 445.01, 509.04)
      ..quadraticBezierTo(445.61, 510.08, 445.61, 511.36)
      ..quadraticBezierTo(445.61, 512.8, 444.8, 513.93)
      ..quadraticBezierTo(443.99, 515.06, 442.4, 515.53)
      ..lineTo(445.73, 521.25)
      ..close()
      ..moveTo(437.92, 513.31)
      ..lineTo(440.1, 513.31)
      ..quadraticBezierTo(441.06, 513.31, 441.55, 512.84)
      ..quadraticBezierTo(442.03, 512.36, 442.03, 511.5)
      ..quadraticBezierTo(442.03, 510.68, 441.55, 510.21)
      ..quadraticBezierTo(441.06, 509.73, 440.1, 509.73)
      ..lineTo(437.92, 509.73)
      ..close(),
    Path()
      ..moveTo(467.78, 509.63)
      ..lineTo(467.78, 512.55)
      ..lineTo(472.49, 512.55)
      ..lineTo(472.49, 515.26)
      ..lineTo(467.78, 515.26)
      ..lineTo(467.78, 518.43)
      ..lineTo(473.11, 518.43)
      ..lineTo(473.11, 521.25)
      ..lineTo(464.26, 521.25)
      ..lineTo(464.26, 506.81)
      ..lineTo(473.11, 506.81)
      ..lineTo(473.11, 509.63)
      ..close(),
    Path()
      ..moveTo(535.12, 521.25)
      ..lineTo(533.78, 519.95)
      ..quadraticBezierTo(531.79, 521.48, 529.01, 521.48)
      ..quadraticBezierTo(527.34, 521.48, 526.11, 520.93)
      ..quadraticBezierTo(524.88, 520.39, 524.21, 519.39)
      ..quadraticBezierTo(523.54, 518.39, 523.54, 517.05)
      ..quadraticBezierTo(523.54, 515.7, 524.27, 514.6)
      ..quadraticBezierTo(525, 513.5, 526.46, 512.8)
      ..quadraticBezierTo(525.93, 512.14, 525.7, 511.53)
      ..quadraticBezierTo(525.47, 510.93, 525.47, 510.21)
      ..quadraticBezierTo(525.47, 509.18, 526.01, 508.33)
      ..quadraticBezierTo(526.54, 507.49, 527.56, 507.01)
      ..quadraticBezierTo(528.58, 506.52, 529.98, 506.52)
      ..quadraticBezierTo(531.4, 506.52, 532.38, 507.04)
      ..quadraticBezierTo(533.37, 507.55, 533.86, 508.42)
      ..quadraticBezierTo(534.36, 509.28, 534.32, 510.31)
      ..lineTo(531.01, 510.31)
      ..quadraticBezierTo(531.03, 509.75, 530.73, 509.45)
      ..quadraticBezierTo(530.43, 509.16, 529.94, 509.16)
      ..quadraticBezierTo(529.44, 509.16, 529.11, 509.44)
      ..quadraticBezierTo(528.78, 509.73, 528.78, 510.18)
      ..quadraticBezierTo(528.78, 510.62, 529.06, 511.09)
      ..quadraticBezierTo(529.34, 511.56, 529.94, 512.18)
      ..lineTo(533.45, 515.61)
      ..quadraticBezierTo(533.49, 515.51, 533.57, 515.37)
      ..quadraticBezierTo(533.64, 515.22, 533.72, 515.04)
      ..lineTo(534.48, 513.74)
      ..lineTo(538, 513.74)
      ..lineTo(537.01, 515.53)
      ..quadraticBezierTo(536.46, 516.75, 535.74, 517.84)
      ..lineTo(539.21, 521.25)
      ..close()
      ..moveTo(531.62, 517.86)
      ..lineTo(528.41, 514.75)
      ..quadraticBezierTo(526.93, 515.51, 526.93, 516.81)
      ..quadraticBezierTo(526.93, 517.59, 527.54, 518.11)
      ..quadraticBezierTo(528.15, 518.64, 529.18, 518.64)
      ..quadraticBezierTo(530.55, 518.64, 531.62, 517.86)
      ..close(),
    Path()
      ..moveTo(605.52, 506.81)
      ..lineTo(605.52, 521.25)
      ..lineTo(602.01, 521.25)
      ..lineTo(602.01, 512.59)
      ..lineTo(598.78, 521.25)
      ..lineTo(595.94, 521.25)
      ..lineTo(592.69, 512.57)
      ..lineTo(592.69, 521.25)
      ..lineTo(589.17, 521.25)
      ..lineTo(589.17, 506.81)
      ..lineTo(593.33, 506.81)
      ..lineTo(597.38, 516.81)
      ..lineTo(601.39, 506.81)
      ..close(),
    Path()
      ..moveTo(633.49, 518.7)
      ..lineTo(628.1, 518.7)
      ..lineTo(627.24, 521.25)
      ..lineTo(623.56, 521.25)
      ..lineTo(628.78, 506.81)
      ..lineTo(632.85, 506.81)
      ..lineTo(638.08, 521.25)
      ..lineTo(634.36, 521.25)
      ..close()
      ..moveTo(632.59, 515.98)
      ..lineTo(630.8, 510.7)
      ..lineTo(629.03, 515.98)
      ..close(),
    Path()
      ..moveTo(669.03, 521.25)
      ..lineTo(665.51, 521.25)
      ..lineTo(659.63, 512.34)
      ..lineTo(659.63, 521.25)
      ..lineTo(656.11, 521.25)
      ..lineTo(656.11, 506.81)
      ..lineTo(659.63, 506.81)
      ..lineTo(665.51, 515.76)
      ..lineTo(665.51, 506.81)
      ..lineTo(669.03, 506.81)
      ..close(),
    Path()
      ..moveTo(691.48, 506.81)
      ..lineTo(691.48, 515.45)
      ..quadraticBezierTo(691.48, 516.75, 692.12, 517.45)
      ..quadraticBezierTo(692.76, 518.14, 693.99, 518.14)
      ..quadraticBezierTo(695.23, 518.14, 695.89, 517.45)
      ..quadraticBezierTo(696.54, 516.75, 696.54, 515.45)
      ..lineTo(696.54, 506.81)
      ..lineTo(700.06, 506.81)
      ..lineTo(700.06, 515.43)
      ..quadraticBezierTo(700.06, 517.36, 699.24, 518.7)
      ..quadraticBezierTo(698.42, 520.04, 697.03, 520.72)
      ..quadraticBezierTo(695.64, 521.39, 693.93, 521.39)
      ..quadraticBezierTo(692.23, 521.39, 690.88, 520.73)
      ..quadraticBezierTo(689.53, 520.06, 688.75, 518.71)
      ..quadraticBezierTo(687.97, 517.36, 687.97, 515.43)
      ..lineTo(687.97, 506.81)
      ..close(),
    Path()
      ..moveTo(728.38, 506.81)
      ..lineTo(728.38, 509.63)
      ..lineTo(722.5, 509.63)
      ..lineTo(722.5, 512.67)
      ..lineTo(726.9, 512.67)
      ..lineTo(726.9, 515.41)
      ..lineTo(722.5, 515.41)
      ..lineTo(722.5, 521.25)
      ..lineTo(718.98, 521.25)
      ..lineTo(718.98, 506.81)
      ..close(),
    Path()
      ..moveTo(755.67, 518.7)
      ..lineTo(750.28, 518.7)
      ..lineTo(749.42, 521.25)
      ..lineTo(745.73, 521.25)
      ..lineTo(750.96, 506.81)
      ..lineTo(755.03, 506.81)
      ..lineTo(760.25, 521.25)
      ..lineTo(756.53, 521.25)
      ..close()
      ..moveTo(754.76, 515.98)
      ..lineTo(752.97, 510.7)
      ..lineTo(751.21, 515.98)
      ..close(),
    Path()
      ..moveTo(784.95, 506.65)
      ..quadraticBezierTo(787.52, 506.65, 789.35, 508)
      ..quadraticBezierTo(791.18, 509.36, 791.8, 511.71)
      ..lineTo(787.93, 511.71)
      ..quadraticBezierTo(787.5, 510.8, 786.71, 510.33)
      ..quadraticBezierTo(785.92, 509.86, 784.91, 509.86)
      ..quadraticBezierTo(783.29, 509.86, 782.28, 510.99)
      ..quadraticBezierTo(781.27, 512.12, 781.27, 514.01)
      ..quadraticBezierTo(781.27, 515.9, 782.28, 517.03)
      ..quadraticBezierTo(783.29, 518.16, 784.91, 518.16)
      ..quadraticBezierTo(785.92, 518.16, 786.71, 517.69)
      ..quadraticBezierTo(787.5, 517.22, 787.93, 516.31)
      ..lineTo(791.8, 516.31)
      ..quadraticBezierTo(791.18, 518.66, 789.35, 520.01)
      ..quadraticBezierTo(787.52, 521.35, 784.95, 521.35)
      ..quadraticBezierTo(782.85, 521.35, 781.2, 520.42)
      ..quadraticBezierTo(779.54, 519.48, 778.62, 517.82)
      ..quadraticBezierTo(777.69, 516.15, 777.69, 514.01)
      ..quadraticBezierTo(777.69, 511.87, 778.62, 510.2)
      ..quadraticBezierTo(779.54, 508.52, 781.2, 507.58)
      ..quadraticBezierTo(782.85, 506.65, 784.95, 506.65)
      ..close(),
    Path()
      ..moveTo(820.8, 506.81)
      ..lineTo(820.8, 509.63)
      ..lineTo(816.97, 509.63)
      ..lineTo(816.97, 521.25)
      ..lineTo(813.46, 521.25)
      ..lineTo(813.46, 509.63)
      ..lineTo(809.63, 509.63)
      ..lineTo(809.63, 506.81)
      ..close(),
    Path()
      ..moveTo(842.47, 506.81)
      ..lineTo(842.47, 515.45)
      ..quadraticBezierTo(842.47, 516.75, 843.11, 517.45)
      ..quadraticBezierTo(843.75, 518.14, 844.98, 518.14)
      ..quadraticBezierTo(846.22, 518.14, 846.87, 517.45)
      ..quadraticBezierTo(847.53, 516.75, 847.53, 515.45)
      ..lineTo(847.53, 506.81)
      ..lineTo(851.05, 506.81)
      ..lineTo(851.05, 515.43)
      ..quadraticBezierTo(851.05, 517.36, 850.23, 518.7)
      ..quadraticBezierTo(849.4, 520.04, 848.02, 520.72)
      ..quadraticBezierTo(846.63, 521.39, 844.92, 521.39)
      ..quadraticBezierTo(843.21, 521.39, 841.87, 520.73)
      ..quadraticBezierTo(840.52, 520.06, 839.74, 518.71)
      ..quadraticBezierTo(838.96, 517.36, 838.96, 515.43)
      ..lineTo(838.96, 506.81)
      ..close(),
    Path()
      ..moveTo(877.33, 521.25)
      ..lineTo(874.33, 515.8)
      ..lineTo(873.48, 515.8)
      ..lineTo(873.48, 521.25)
      ..lineTo(869.97, 521.25)
      ..lineTo(869.97, 506.81)
      ..lineTo(875.87, 506.81)
      ..quadraticBezierTo(877.58, 506.81, 878.78, 507.41)
      ..quadraticBezierTo(879.98, 508, 880.58, 509.04)
      ..quadraticBezierTo(881.18, 510.08, 881.18, 511.36)
      ..quadraticBezierTo(881.18, 512.8, 880.36, 513.93)
      ..quadraticBezierTo(879.55, 515.06, 877.97, 515.53)
      ..lineTo(881.3, 521.25)
      ..close()
      ..moveTo(873.48, 513.31)
      ..lineTo(875.66, 513.31)
      ..quadraticBezierTo(876.63, 513.31, 877.11, 512.84)
      ..quadraticBezierTo(877.6, 512.36, 877.6, 511.5)
      ..quadraticBezierTo(877.6, 510.68, 877.11, 510.21)
      ..quadraticBezierTo(876.63, 509.73, 875.66, 509.73)
      ..lineTo(873.48, 509.73)
      ..close(),
    Path()
      ..moveTo(903.34, 506.81)
      ..lineTo(903.34, 521.25)
      ..lineTo(899.83, 521.25)
      ..lineTo(899.83, 506.81)
      ..close(),
    Path()
      ..moveTo(935.26, 521.25)
      ..lineTo(931.74, 521.25)
      ..lineTo(925.86, 512.34)
      ..lineTo(925.86, 521.25)
      ..lineTo(922.34, 521.25)
      ..lineTo(922.34, 506.81)
      ..lineTo(925.86, 506.81)
      ..lineTo(931.74, 515.76)
      ..lineTo(931.74, 506.81)
      ..lineTo(935.26, 506.81)
      ..close(),
    Path()
      ..moveTo(963.85, 511.38)
      ..quadraticBezierTo(963.46, 510.66, 962.73, 510.28)
      ..quadraticBezierTo(961.99, 509.9, 961.01, 509.9)
      ..quadraticBezierTo(959.3, 509.9, 958.27, 511.02)
      ..quadraticBezierTo(957.24, 512.14, 957.24, 514.01)
      ..quadraticBezierTo(957.24, 516.01, 958.32, 517.13)
      ..quadraticBezierTo(959.4, 518.25, 961.3, 518.25)
      ..quadraticBezierTo(962.59, 518.25, 963.49, 517.59)
      ..quadraticBezierTo(964.38, 516.93, 964.79, 515.7)
      ..lineTo(960.33, 515.7)
      ..lineTo(960.33, 513.11)
      ..lineTo(967.98, 513.11)
      ..lineTo(967.98, 516.38)
      ..quadraticBezierTo(967.59, 517.69, 966.65, 518.82)
      ..quadraticBezierTo(965.72, 519.95, 964.28, 520.65)
      ..quadraticBezierTo(962.84, 521.35, 961.03, 521.35)
      ..quadraticBezierTo(958.89, 521.35, 957.21, 520.42)
      ..quadraticBezierTo(955.54, 519.48, 954.6, 517.82)
      ..quadraticBezierTo(953.67, 516.15, 953.67, 514.01)
      ..quadraticBezierTo(953.67, 511.87, 954.6, 510.2)
      ..quadraticBezierTo(955.54, 508.52, 957.2, 507.58)
      ..quadraticBezierTo(958.87, 506.65, 961.01, 506.65)
      ..quadraticBezierTo(963.6, 506.65, 965.38, 507.9)
      ..quadraticBezierTo(967.16, 509.16, 967.73, 511.38)
      ..close(),
  ];
}
