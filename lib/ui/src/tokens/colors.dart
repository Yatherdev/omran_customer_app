import 'package:flutter/widgets.dart';

/// Omran color tokens. Source: docs/spec/02_DESIGN_PROMPT.md section 3.
/// Do not add colors outside these ramps except neutral white.
abstract final class OmranColors {
  // Oak (primary, warm wood) 100-900.
  static const Color oak100 = Color(0xFFFBF6EE);
  static const Color oak200 = Color(0xFFF4EADA);
  static const Color oak300 = Color(0xFFE9D6B8);
  static const Color oak400 = Color(0xFFDDBE92);
  static const Color oak500 = Color(0xFFCFA46B);
  static const Color oak600 = Color(0xFFB98547);
  static const Color oak700 = Color(0xFF9A6A36);
  static const Color oak800 = Color(0xFF7A5233);
  static const Color oak900 = Color(0xFF553822);

  // Sage (success, calm, "available") 100-900.
  static const Color sage100 = Color(0xFFF2F7F3);
  static const Color sage200 = Color(0xFFE3EDE5);
  static const Color sage300 = Color(0xFFCFE0D3);
  static const Color sage400 = Color(0xFFBFD4C5);
  static const Color sage500 = Color(0xFFA5C1AE);
  static const Color sage600 = Color(0xFF8FB09B);
  static const Color sage700 = Color(0xFF779A85);
  static const Color sage800 = Color(0xFF5F7F6B);
  static const Color sage900 = Color(0xFF3F5A49);

  // Clay (warning, problem only) 100-900.
  static const Color clay100 = Color(0xFFFCF1EE);
  static const Color clay200 = Color(0xFFF6D9D1);
  static const Color clay300 = Color(0xFFEDB9AC);
  static const Color clay400 = Color(0xFFE39A88);
  static const Color clay500 = Color(0xFFD9826B);
  static const Color clay600 = Color(0xFFC76A4F);
  static const Color clay700 = Color(0xFFB8402F);
  static const Color clay800 = Color(0xFF8F3022);
  static const Color clay900 = Color(0xFF5F2016);

  // Extra values used in the PDF.
  static const Color white = Color(0xFFFFFFFF);
  static const Color accentGold = Color(0xFFD39A4A);
  static const Color buttonBrown = Color(0xFF8A5B38);
  static const Color textBrown = Color(0xFF6B4528);
  static const Color deepText = Color(0xFF2B1D14);
  static const Color background = oak100;
  static const Color softChip = Color(0xFFF0E2CB);
  static const Color border = oak300;
  static const Color infoChipBg = Color(0xFFD9E6F3);
  static const Color infoChipText = Color(0xFF1F4D7A);
  static const Color orangeChipBg = Color(0xFFFBE5C8);
  static const Color orangeChipText = Color(0xFF8A5207);

  // Featured/hero gradient stops.
  static const Color heroGradientStart = Color(0xFF9A6A40);
  static const Color heroGradientEnd = Color(0xFFCFA46B);

  // Camera screen surface (the only darker surface, charcoal brown).
  static const Color cameraSurface = Color(0xFF3A2A1E);

  // Soft warm shadow used on cards.
  static const Color cardShadow = Color(0x1A7A5233);
}
