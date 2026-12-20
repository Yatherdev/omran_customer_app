import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'responsive.dart';

/// Every text style the screens use. No widget builds a TextStyle and no file
/// outside this one writes a fontSize.
///
/// The number passed to [_style] is the design size. [Sizes.f] scales it for the
/// phone in hand and clamps it to the style's own floor and ceiling, so small
/// text stays readable and large text never becomes a poster. Line heights are
/// unitless multipliers, so they always follow the font size.
final class AppText {
  const AppText(this._sizes);

  final Sizes _sizes;

  static AppText of(BuildContext context) => AppText(Sizes.of(context));

  static const String kufi = 'NotoKufiArabic';
  static const String sans = 'NotoSansArabic';

  TextStyle _style({
    required double size,
    required FontWeight weight,
    Color? color,
    String family = sans,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: _sizes.f(size),
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );

  TextStyle get brandDisplay => _style(
      size: 34,
      weight: FontWeight.w800,
      color: AppColors.heading,
      height: 1.3,
      family: kufi);

  TextStyle get display => _style(
      size: 28, weight: FontWeight.w700, color: AppColors.heading, height: 1.35);

  TextStyle get title => _style(
      size: 20, weight: FontWeight.w700, color: AppColors.heading, height: 1.4);

  TextStyle get section => _style(
      size: 16, weight: FontWeight.w700, color: AppColors.heading, height: 1.4);

  TextStyle get body => _style(
      size: 14, weight: FontWeight.w400, color: AppColors.body, height: 1.6);

  TextStyle get bodyMedium => _style(
      size: 14, weight: FontWeight.w500, color: AppColors.body, height: 1.6);

  TextStyle get caption => _style(
      size: 12, weight: FontWeight.w400, color: AppColors.muted, height: 1.5);

  TextStyle get tiny => _style(
      size: 10, weight: FontWeight.w400, color: AppColors.muted, height: 1.4);

  /// درجة أصغر من السلم الأساسي — لصفحة توقيع العقد.
  TextStyle get titleSm => _style(
      size: 18, weight: FontWeight.w700, color: AppColors.heading, height: 1.4);

  TextStyle get sectionSm => _style(
      size: 15, weight: FontWeight.w700, color: AppColors.heading, height: 1.4);

  TextStyle get bodySm => _style(
      size: 13, weight: FontWeight.w400, color: AppColors.body, height: 1.6);

  TextStyle get captionSm => _style(
      size: 11, weight: FontWeight.w400, color: AppColors.muted, height: 1.5);

  TextStyle get authField =>
      _style(size: 15, weight: FontWeight.w400, color: AppColors.heading);

  TextStyle get authLabel =>
      _style(size: 13, weight: FontWeight.w600, color: AppColors.fieldLabel);

  TextStyle get authCaption =>
      _style(size: 13, weight: FontWeight.w400, color: AppColors.faint);

  TextStyle get authMeta =>
      _style(size: 13, weight: FontWeight.w400, color: AppColors.fieldLabel);

  TextStyle get authAction =>
      _style(size: 13, weight: FontWeight.w700, color: AppColors.heading);

  TextStyle get authLink =>
      _style(size: 13, weight: FontWeight.w600, color: AppColors.heading);

  TextStyle get authLinkMuted =>
      _style(size: 13, weight: FontWeight.w600, color: AppColors.faint);

  TextStyle get authNote => _style(
      size: 12.5, weight: FontWeight.w400, color: AppColors.faint, height: 1.65);

  TextStyle get authError => _style(
      size: 12.5, weight: FontWeight.w400, color: AppColors.error, height: 1.65);

  TextStyle get authRule => _style(
      size: 12.5,
      weight: FontWeight.w400,
      color: AppColors.fieldLabel,
      height: 1.5);

  TextStyle get authButton => _style(
      size: 15,
      weight: FontWeight.w700,
      color: AppColors.onAccent,
      letterSpacing: -0.2);

  TextStyle get authOtp =>
      _style(size: 20, weight: FontWeight.w600, color: AppColors.heading);

  TextStyle get authHeadline => _style(
      size: 24, weight: FontWeight.w700, color: AppColors.heading, height: 1.3);

  TextStyle get authSubtitle => _style(
      size: 13, weight: FontWeight.w400, color: AppColors.faint, height: 1.5);

  TextStyle get authTagline =>
      _style(size: 15, weight: FontWeight.w700, color: AppColors.heading);

  TextStyle get authTaglineSub =>
      _style(size: 12, weight: FontWeight.w400, color: AppColors.faint);

  TextStyle get authTerms => _style(
      size: 10, weight: FontWeight.w400, color: AppColors.faint, height: 1.65);

  TextStyle get authToast =>
      _style(size: 12.5, weight: FontWeight.w400, color: AppColors.white);

  // ---- Glass language. Sizes are the design values from the approved screens. ----
  TextStyle get glassHeroNumber => _style(
      size: 46, weight: FontWeight.w800, color: AppColors.primary,
      family: kufi, height: 1.18, letterSpacing: -1.2);
  TextStyle get glassHeroUnit =>
      _style(size: 12, weight: FontWeight.w700, color: AppColors.glassGold);
  TextStyle get glassLabel =>
      _style(size: 11, weight: FontWeight.w400, color: AppColors.glassLabel);
  TextStyle get glassFigureValue => _style(
      size: 19, weight: FontWeight.w700, color: AppColors.primary, letterSpacing: -0.2);
  TextStyle get glassFigureLabel =>
      _style(size: 9, weight: FontWeight.w400, color: AppColors.glassMeta);
  TextStyle get glassPercent =>
      _style(size: 11, weight: FontWeight.w700, color: AppColors.glassWarm);
  TextStyle get glassChip =>
      _style(size: 9.5, weight: FontWeight.w700, color: AppColors.glassWarm);
  TextStyle get glassOkChip =>
      _style(size: 9.5, weight: FontWeight.w700, color: AppColors.success);
  TextStyle get glassQuickLabel =>
      _style(size: 10, weight: FontWeight.w700, color: AppColors.glassQuickLabel);
  TextStyle get glassSectionLink =>
      _style(size: 11, weight: FontWeight.w700, color: AppColors.glassLink);
  TextStyle get glassRowTitle =>
      _style(size: 14.5, weight: FontWeight.w700, color: AppColors.glassInk);
  TextStyle get glassRowSub =>
      _style(size: 10, weight: FontWeight.w400, color: AppColors.glassFaint);
  TextStyle get glassRowAmount => _style(
      size: 17, weight: FontWeight.w700, color: AppColors.glassInk, letterSpacing: -0.2);
  TextStyle get glassRowAmountSub =>
      _style(size: 9, weight: FontWeight.w500, color: AppColors.glassFaint);
  TextStyle get glassStatValue => _style(
      size: 18, weight: FontWeight.w700, color: AppColors.primary, letterSpacing: -0.2);
  TextStyle get glassStatLabel =>
      _style(size: 9.5, weight: FontWeight.w400, color: AppColors.glassFaint);
  TextStyle get glassSummary =>
      _style(size: 11, weight: FontWeight.w400, color: AppColors.glassLabel);
  TextStyle get glassWarrantyTitle =>
      _style(size: 14, weight: FontWeight.w700, color: AppColors.glassInk);
  TextStyle get glassWarrantyLeft =>
      _style(size: 13, weight: FontWeight.w700, color: AppColors.glassInk);
  TextStyle get glassWarrantyNo => _style(
      size: 9.5, weight: FontWeight.w400, color: AppColors.glassMeta, letterSpacing: 0.3);
  TextStyle get glassCompany =>
      _style(size: 15, weight: FontWeight.w700, color: AppColors.glassInk);
  TextStyle get glassCompanyMeta => _style(
      size: 10, weight: FontWeight.w400, color: AppColors.glassSoft, height: 1.85);
  TextStyle get glassReceiptNo =>
      _style(size: 10.5, weight: FontWeight.w400, color: AppColors.glassSoft);
  TextStyle get glassKvLabel =>
      _style(size: 10.5, weight: FontWeight.w400, color: AppColors.glassFaint);
  TextStyle get glassKvValue =>
      _style(size: 12, weight: FontWeight.w700, color: AppColors.glassInk);
  TextStyle get glassAmount => _style(
      size: 40, weight: FontWeight.w800, color: AppColors.primary,
      family: kufi, height: 1.2, letterSpacing: -1);
  TextStyle get glassNote => _style(
      size: 9.5, weight: FontWeight.w400, color: AppColors.glassMeta, height: 1.7);
  TextStyle get glassButton =>
      _style(size: 14, weight: FontWeight.w700, color: AppColors.glassButtonInk);
}

/// The dense scale used by the card and row kit. It runs one step smaller than
/// [AppText] because those widgets were drawn at a smaller size.
final class AppType {
  const AppType(this._sizes);

  final Sizes _sizes;

  static AppType of(BuildContext context) => AppType(Sizes.of(context));

  static const String family = AppText.sans;

  TextStyle _style({
    required double size,
    required FontWeight weight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: _sizes.f(size),
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );

  TextStyle get display => _style(
      size: 26,
      weight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.6);

  TextStyle get hero => _style(
      size: 19, weight: FontWeight.w700, height: 1.35, letterSpacing: -0.3);

  TextStyle get hero17 => _style(
      size: 17, weight: FontWeight.w700, height: 1.35, letterSpacing: -0.3);

  TextStyle get heroSmall => _style(
      size: 11.5,
      weight: FontWeight.w400,
      height: 1.55,
      color: AppColors.fieldLabel);

  TextStyle get title => _style(size: 15, weight: FontWeight.w700, height: 1.3);

  TextStyle get section => _style(
      size: 11, weight: FontWeight.w700, height: 1.4);

  TextStyle get sectionHead =>
      _style(size: 12.5, weight: FontWeight.w700, height: 1.3);

  TextStyle get sectionCardTitle =>
      _style(size: 11, weight: FontWeight.w700, height: 1.35);

  TextStyle get sectionCardCaption => _style(
      size: 9,
      weight: FontWeight.w400,
      height: 1.4,
      color: AppColors.fieldLabel);

  TextStyle get body => _style(size: 13, weight: FontWeight.w400, height: 1.5);

  TextStyle get bodyStrong =>
      _style(size: 13, weight: FontWeight.w600, height: 1.5);

  TextStyle get fieldValue =>
      _style(size: 14, weight: FontWeight.w600, height: 1.4);

  TextStyle get button => _style(size: 14.5, weight: FontWeight.w700, height: 1.2);

  TextStyle get buttonSecondary =>
      _style(size: 13.5, weight: FontWeight.w600, height: 1.2);

  TextStyle get label => _style(size: 10.5, weight: FontWeight.w600, height: 1.4);

  TextStyle get caption =>
      _style(size: 11, weight: FontWeight.w400, height: 1.5);

  TextStyle get tiny => _style(size: 10, weight: FontWeight.w400, height: 1.4);

  TextStyle get pill => _style(size: 9.5, weight: FontWeight.w600, height: 1.2);

  TextStyle get dropLabel =>
      _style(size: 12.5, weight: FontWeight.w700, height: 1.2);

  TextStyle get chipLabel =>
      _style(size: 11, weight: FontWeight.w600, height: 1.2);

  TextStyle get headerSub => _style(
      size: 10.5,
      weight: FontWeight.w400,
      height: 1.4,
      color: AppColors.fieldLabel);

  TextStyle get summaryEdit => _style(
      size: 10.5,
      weight: FontWeight.w600,
      height: 1.4,
      color: AppColors.accent);

  TextStyle get numCircleText =>
      _style(size: 10, weight: FontWeight.w700, height: 1.2);

  TextStyle get rowLabel =>
      _style(size: 11.5, weight: FontWeight.w400, height: 1.3);

  TextStyle get rowLabelPicked =>
      _style(size: 11.5, weight: FontWeight.w700, height: 1.3);
}
