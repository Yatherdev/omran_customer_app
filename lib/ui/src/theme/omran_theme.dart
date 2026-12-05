import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Omran theme. Light warm palette only; RTL is set by the app.
ThemeData buildOmranTheme() {
  final base = ThemeData.light(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: OmranColors.background,
    canvasColor: OmranColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: OmranColors.buttonBrown,
      onPrimary: OmranColors.white,
      secondary: OmranColors.accentGold,
      onSecondary: const Color(0xFF3B2616),
      surface: OmranColors.white,
      onSurface: OmranColors.deepText,
      error: OmranColors.clay700,
    ),
    textTheme: base.textTheme
        .apply(fontFamily: OmranText.sans, bodyColor: OmranColors.deepText)
        .copyWith(
          displayLarge: OmranText.display,
          headlineMedium: OmranText.title,
          titleLarge: OmranText.section,
          bodyLarge: OmranText.body,
          bodyMedium: OmranText.bodyMedium,
          bodySmall: OmranText.caption,
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: OmranColors.background,
      foregroundColor: OmranColors.deepText,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: OmranText.title,
    ),
    cardTheme: CardThemeData(
      color: OmranColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OmranRadius.card),
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(
      color: OmranColors.border,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: OmranColors.oak900,
      contentTextStyle: OmranText.bodyMedium.copyWith(color: OmranColors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OmranRadius.tile),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: OmranColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(OmranRadius.sheetTop),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: OmranColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OmranRadius.card),
      ),
      titleTextStyle: OmranText.section,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: OmranColors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: OmranSpace.x4,
        vertical: OmranSpace.x3,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(OmranRadius.button),
        borderSide: const BorderSide(color: OmranColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(OmranRadius.button),
        borderSide: const BorderSide(color: OmranColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(OmranRadius.button),
        borderSide: const BorderSide(
          color: OmranColors.buttonBrown,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(OmranRadius.button),
        borderSide: const BorderSide(color: OmranColors.clay700),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(OmranRadius.button),
        borderSide: const BorderSide(color: OmranColors.clay700, width: 1.5),
      ),
      labelStyle: OmranText.bodyMedium,
      hintStyle: OmranText.body.copyWith(color: OmranColors.oak500),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: OmranColors.buttonBrown,
    ),
  );
}
