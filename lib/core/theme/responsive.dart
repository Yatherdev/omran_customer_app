import 'package:flutter/widgets.dart';

/// Turns a design number into a number on this phone. Nothing else in the app
/// multiplies by a screen size.
///
/// Screens are drawn on a canvas [designWidth] wide. Every length and every
/// font size goes through [d] and [f], so a 360dp phone and a 430dp phone show
/// the same design, smaller or larger. At [designWidth] the scale is exactly
/// 1.0 and every value renders as drawn.
@immutable
class Sizes {
  const Sizes({
    required this.width,
    required this.height,
    required this.scale,
    required this.textScale,
  });

  /// Width the screens were designed on. Changing this one number re-bases the
  /// whole app.
  static const double designWidth = 412;

  /// Layout: a 360dp phone clamps at 0.90, a 430dp phone lands on 1.04.
  static const double minScale = 0.90;
  static const double maxScale = 1.10;

  /// Text: the raw factor, before each style clamps itself.
  static const double minTextScale = 0.88;
  static const double maxTextScale = 1.12;

  /// No style grows or shrinks more than this share of its own size.
  static const double textRange = 0.06;

  /// Smallest change a style is allowed to make, in points.
  static const double textStep = 0.5;

  /// Real screen width in dp.
  final double width;

  /// Real screen height in dp.
  final double height;

  /// Layout factor. 1.0 at [designWidth].
  final double scale;

  /// Text factor. 1.0 at [designWidth].
  final double textScale;

  bool get isCompact => width < 360;

  bool get isWide => width >= 600;

  /// Content stops growing here, so a tablet does not stretch a card edge to
  /// edge.
  double get contentWidth => isWide ? 560 * scale : width;

  static Sizes of(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    if (media == null) return _fallback;
    return _compute(media.size);
  }

  /// The same numbers above the first MediaQuery, where the theme is built.
  static Sizes fromView(BuildContext context) {
    final view = View.maybeOf(context);
    if (view == null) return _fallback;
    final ratio = view.devicePixelRatio == 0 ? 1.0 : view.devicePixelRatio;
    return _compute(view.physicalSize / ratio);
  }

  /// Any length: padding, gap, radius, icon, border width, elevation.
  double d(double design) => design * scale;

  /// A font size. Each style keeps its own floor and ceiling, so 9.5 stays
  /// readable on a small phone and 34 does not become a poster on a large one.
  double f(double design) {
    final floor = design - _step(design);
    final ceil = design + _step(design);
    return (design * textScale).clamp(floor, ceil).toDouble();
  }

  double _step(double design) {
    final share = design * textRange;
    return share < textStep ? textStep : share;
  }

  EdgeInsets pad(EdgeInsets design) => design * scale;

  BorderRadius radius(double design) => BorderRadius.circular(d(design));

  /// For callers with no context, such as a top-level theme builder.
  static Sizes fromDispatcher() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return _fallback;
    final view = views.first;
    final ratio = view.devicePixelRatio == 0 ? 1.0 : view.devicePixelRatio;
    return _compute(view.physicalSize / ratio);
  }

  static const Sizes _fallback = Sizes(
    width: designWidth,
    height: 844,
    scale: 1,
    textScale: 1,
  );

  static Sizes _compute(Size size) {
    final raw = size.width / designWidth;
    return Sizes(
      width: size.width,
      height: size.height,
      scale: raw.clamp(minScale, maxScale).toDouble(),
      textScale: raw.clamp(minTextScale, maxTextScale).toDouble(),
    );
  }
}

extension SizesOnContext on BuildContext {
  Sizes get sizes => Sizes.of(this);
}
