import 'package:flutter/material.dart';

import 'colors.dart';

/// Omran text styles. Two families only:
/// - Noto Kufi Arabic: wordmark, brand headlines, campaign lines.
/// - Noto Sans Arabic: every app screen (400/500/700).
/// Western digits everywhere. No emdash in any UI string.
abstract final class AppText {
  static const String kufi = 'NotoKufiArabic';
  static const String sans = 'NotoSansArabic';

  // Brand display: 34/800 Kufi (C1, C3, campaign).
  static const TextStyle brandDisplay = TextStyle(
    fontFamily: kufi,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    height: 1.3,
    color: AppColors.heading,
  );

  // Display: 28/700.
  static const TextStyle display = TextStyle(
    fontFamily: sans,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: AppColors.heading,
  );

  // Title: 20/700.
  static const TextStyle title = TextStyle(
    fontFamily: sans,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AppColors.heading,
  );

  // Section: 16/700.
  static const TextStyle section = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AppColors.heading,
  );

  // Body: 14/400, line-height 1.6.
  static const TextStyle body = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: AppColors.body,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.6,
    color: AppColors.body,
  );

  // Caption: 12/400.
  static const TextStyle caption = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.muted,
  );

  // Tiny: 10/400.
  static const TextStyle tiny = TextStyle(
    fontFamily: sans,
    fontSize: 10,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.muted,
  );

  // Auth screens (auth_v2).
  static const TextStyle authField = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.heading,
  );

  static const TextStyle authLabel = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.fieldLabel,
  );

  static const TextStyle authCaption = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.faint,
  );

  static const TextStyle authMeta = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.fieldLabel,
  );

  static const TextStyle authAction = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: AppColors.heading,
  );

  static const TextStyle authLink = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.heading,
  );

  static const TextStyle authLinkMuted = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.faint,
  );

  static const TextStyle authNote = TextStyle(
    fontFamily: sans,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.65,
    color: AppColors.faint,
  );

  static const TextStyle authError = TextStyle(
    fontFamily: sans,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.65,
    color: AppColors.error,
  );

  static const TextStyle authRule = TextStyle(
    fontFamily: sans,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.fieldLabel,
  );

  static const TextStyle authButton = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppColors.onAccent,
  );

  static const TextStyle authOtp = TextStyle(
    fontFamily: sans,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.heading,
  );

  static const TextStyle authHeadline = TextStyle(
    fontFamily: sans,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.heading,
  );

  static const TextStyle authSubtitle = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.faint,
  );

  static const TextStyle authTagline = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.heading,
  );

  static const TextStyle authTaglineSub = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.faint,
  );

  static const TextStyle authTerms = TextStyle(
    fontFamily: sans,
    fontSize: 10,
    fontWeight: FontWeight.w400,
    height: 1.65,
    color: AppColors.faint,
  );

  static const TextStyle authToast = TextStyle(
    fontFamily: sans,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: Colors.white,
  );
}
