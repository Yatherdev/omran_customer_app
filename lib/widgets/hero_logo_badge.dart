import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The full OMRAN lockup (wordmark + roof arc + brackets + orange R tile +
/// "FURNITURE & MANUFACTURING") on a soft dark scrim, top-left of the home
/// hero card.
class HeroLogoBadge extends StatelessWidget {
  const HeroLogoBadge({super.key, required this.cardWidth});

  /// Width of the hero card, used so the logo scales with the card.
  final double cardWidth;

  /// Full OMRAN lockup for light ink.
  static const String _lockup = 'assets/brand/omran-lockup-light.svg';

  @override
  Widget build(BuildContext context) {
    final double width = cardWidth * 0.22;
    return IgnorePointer(
      child: Container(
        width: width,
        padding: EdgeInsets.all(width * 0.06),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width * 0.08),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Colors.black54, Colors.transparent],
          ),
        ),
        child: SvgPicture.asset(_lockup),
      ),
    );
  }
}
