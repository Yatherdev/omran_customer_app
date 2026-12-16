import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/colors.dart' as palette;

/// Quotation-flow palette — bound to the single app palette wherever the hex
/// matches exactly; unmatched values stay local with a note.
///
/// Moved out of the old quote_doc.dart so the document widget, the screen and
/// the confirmation sheet share one palette. Nothing else changed.
abstract final class Q {
  static const page = palette.AppColors.page;
  static const sheet = palette.AppColors.surface;
  static const sheetBorder = palette.AppColors.sheetBorder;
  static const rowLine = palette.AppColors.rowLine;
  static const dash = palette.AppColors.dashedLine;
  static const barLine = palette.AppColors.hairline;
  static const btnLine = palette.AppColors.quietLine;
  static const tile = palette.AppColors.cardTop;
  static const btnText = palette.AppColors.onDarkSoft;
  static const ink = palette.AppColors.heading;
  static const primary = palette.AppColors.primary;
  static const money = palette.AppColors.body;
  static const label = palette.AppColors.quietText;
  static const gold = palette.AppColors.labelSection;
  static const copper = palette.AppColors.accent;
  static const orange = palette.AppColors.brandOrange;
  static const quiet = palette.AppColors.quieterText;
  static const fail = palette.AppColors.deepError;
  static const ok = palette.AppColors.deepSuccess;
  static const okBg = palette.AppColors.successTint;
  static const okBorder = palette.AppColors.successBorder;
  static const warnBg = palette.AppColors.warningTint;
  static const warnFg = palette.AppColors.warning;
  static const warnBorder = palette.AppColors.warningBorder;
  static const approvedBg = palette.AppColors.approvedTint;
  static const failBg = palette.AppColors.errorTint;
  static const approvedBorder = palette.AppColors.approvedBorder;

  static const amiri = 'Amiri';
  static const plex = 'IBMPlexSansArabic';

  /// LTR wrapper for numbers, dates and codes so they never reverse.
  static Widget ltr(Widget child) => Directionality(
        textDirection: ui.TextDirection.ltr,
        child: child,
      );
}
