import 'package:flutter/material.dart';

/// A soft shine that sweeps across the «ابدأ طلب جديد» button every 2.5 s.
///
/// Purely decorative: it never takes a touch, and it never changes the
/// button's size, colour, text or tap behaviour.
///
/// NOTE: the pack asked for a Lottie file (assets/lottie/cta_shine.json),
/// which was not included in the delivered zip. This is the same effect —
/// one soft diagonal white sweep, ~0.65 s visible inside a 2.5 s loop —
/// drawn with a plain AnimationController instead of adding the lottie
/// package for a single 864-byte animation.
class CtaShine extends StatefulWidget {
  const CtaShine({super.key, required this.borderRadius});

  /// Same corner radius as the button it covers, so the shine is clipped
  /// inside the button shape.
  final BorderRadius borderRadius;

  @override
  State<CtaShine> createState() => _CtaShineState();
}

class _CtaShineState extends State<CtaShine>
    with SingleTickerProviderStateMixin {
  static const Duration _loop = Duration(milliseconds: 2500);

  /// The sweep occupies the first ~44% of the loop (~1.1 s), then rests.
  static const double _sweepFraction = 0.44;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _loop,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final double t = _controller.value;
            if (t >= _sweepFraction) return const SizedBox.expand();
            final double p = t / _sweepFraction;
            return Stack(
              children: [
                // A wide soft band, wider than the button, rotated so the
                // sweep reads diagonal.
                FractionalTranslation(
                  translation: Offset(-1.2 + p * 2.4, 0),
                  child: Transform.rotate(
                    angle: -0.6,
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Color(0x66FFFFFF),
                            Colors.transparent,
                          ],
                          stops: [0.35, 0.5, 0.65],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
