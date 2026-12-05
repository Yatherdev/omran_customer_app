import 'package:flutter/material.dart';

import '../tokens/colors.dart';

/// Omran text styles. Two families only:
/// - Noto Kufi Arabic: wordmark, brand headlines, campaign lines.
/// - Noto Sans Arabic: every app screen (400/500/700).
/// Western digits everywhere. No emdash in any UI string.
abstract final class OmranText {
  static const String kufi = 'NotoKufiArabic';
  static const String sans = 'NotoSansArabic';

  // Brand display: 34/800 Kufi (C1, C3, campaign).
  static const TextStyle brandDisplay = TextStyle(
    fontFamily: kufi,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    height: 1.3,
    color: OmranColors.textBrown,
  );

  // Display: 28/700.
  static const TextStyle display = TextStyle(
    fontFamily: sans,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: OmranColors.deepText,
  );

  // Title: 20/700.
  static const TextStyle title = TextStyle(
    fontFamily: sans,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: OmranColors.deepText,
  );

  // Section: 16/700.
  static const TextStyle section = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: OmranColors.deepText,
  );

  // Body: 14/400, line-height 1.6.
  static const TextStyle body = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: OmranColors.deepText,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.6,
    color: OmranColors.deepText,
  );

  // Caption: 12/400.
  static const TextStyle caption = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: OmranColors.textBrown,
  );

  // Tiny: 10/400.
  static const TextStyle tiny = TextStyle(
    fontFamily: sans,
    fontSize: 10,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: OmranColors.textBrown,
  );
}
