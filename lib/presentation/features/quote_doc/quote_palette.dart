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
  static const sheetBorder = Color(0xFFDDD5CA); // not in palette yet
  static const rowLine = Color(0xFFEFE9E0); // not in palette yet
  static const dash = Color(0xFFCFC2B2); // not in palette yet
  static const barLine = palette.AppColors.hairline;
  static const btnLine = Color(0xFFD8CFC3); // not in palette yet
  static const tile = palette.AppColors.cardTop;
  static const btnText = Color(0xFFF6EEE0); // not in palette yet
  static const ink = palette.AppColors.heading;
  static const primary = palette.AppColors.primary;
  static const money = palette.AppColors.body;
  static const label = Color(0xFF7A6B5E); // not in palette yet
  static const gold = palette.AppColors.labelSection;
  static const copper = palette.AppColors.accent;
  static const orange = palette.AppColors.brandOrange;
  static const quiet = Color(0xFF8A7C6F); // not in palette yet
  static const fail = Color(0xFF8C3A2B); // not in palette yet
  static const ok = Color(0xFF3F6B4E); // not in palette yet

  static const amiri = 'Amiri';
  static const plex = 'IBMPlexSansArabic';

  /// LTR wrapper for numbers, dates and codes so they never reverse.
  static Widget ltr(Widget child) => Directionality(
        textDirection: ui.TextDirection.ltr,
        child: child,
      );
}
