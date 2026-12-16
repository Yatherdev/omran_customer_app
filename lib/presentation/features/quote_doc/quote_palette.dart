import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../../core/theme/theme.dart';


/// Quotation-flow palette — bound to the single app palette wherever the hex
/// matches exactly; unmatched values stay local with a note.
///
/// Moved out of the old quote_doc.dart so the document widget, the screen and
/// the confirmation sheet share one palette. Nothing else changed.
abstract final class Q {
  static const page = AppColors.page;
  static const sheet = AppColors.surface;
  static const sheetBorder = AppColors.sheetBorder;
  static const rowLine = AppColors.rowLine;
  static const dash = AppColors.dashedLine;
  static const barLine = AppColors.hairline;
  static const btnLine = AppColors.quietLine;
  static const tile = AppColors.cardTop;
  static const btnText = AppColors.onDarkSoft;
  static const ink = AppColors.heading;
  static const primary = AppColors.primary;
  static const money = AppColors.body;
  static const label = AppColors.quietText;
  static const gold = AppColors.labelSection;
  static const copper = AppColors.accent;
  static const orange = AppColors.brandOrange;
  static const quiet = AppColors.quieterText;
  static const fail = AppColors.deepError;
  static const ok = AppColors.deepSuccess;
  static const okBg = AppColors.successTint;
  static const okBorder = AppColors.successBorder;
  static const warnBg = AppColors.warningTint;
  static const warnFg = AppColors.warning;
  static const warnBorder = AppColors.warningBorder;
  static const approvedBg = AppColors.approvedTint;
  static const failBg = AppColors.errorTint;
  static const approvedBorder = AppColors.approvedBorder;

  static const amiri = 'Amiri';
  static const plex = 'IBMPlexSansArabic';

  /// LTR wrapper for numbers, dates and codes so they never reverse.
  static Widget ltr(Widget child) => Directionality(
        textDirection: ui.TextDirection.ltr,
        child: child,
      );
}
