import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';
import 'responsive.dart';

/// The app theme, built from the tokens only. Light warm palette; the app is
/// always Arabic, so direction comes from the locale.
ThemeData buildAppTheme(Sizes sizes) {
  final text = AppText(sizes);
  final base = ThemeData.light(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.page,
    canvasColor: AppColors.page,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.accent,
      onSecondary: AppColors.onPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.heading,
      error: AppColors.error,
    ),
    textTheme: base.textTheme
        .apply(fontFamily: AppText.sans, bodyColor: AppColors.heading)
        .copyWith(
          displayLarge: text.pageTitle.copyWith(color: AppColors.heading),
          headlineMedium: text.pageTitle.copyWith(color: AppColors.heading),
          titleLarge: text.sectionTitle.copyWith(color: AppColors.heading),
          bodyLarge: text.body.copyWith(color: AppColors.body),
          bodyMedium: text.body.copyWith(color: AppColors.body),
          bodySmall: text.caption.copyWith(color: AppColors.muted),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.heading,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: text.pageTitle.copyWith(color: AppColors.heading),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: sizes.radius(AppRadius.card)),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.hairline,
      thickness: sizes.d(AppBorder.hairline),
      space: sizes.d(AppBorder.hairline),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.heading,
      contentTextStyle: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: sizes.radius(AppRadius.tile)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(sizes.d(AppRadius.sheetTop)),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: sizes.radius(AppRadius.card)),
      titleTextStyle: text.sectionTitle.copyWith(color: AppColors.heading),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inputFill,
      contentPadding: sizes.pad(
        const EdgeInsets.symmetric(
          horizontal: AppSpace.s16,
          vertical: AppSpace.s12,
        ),
      ),
      border: _fieldBorder(sizes, AppColors.inputBorder),
      enabledBorder: _fieldBorder(sizes, AppColors.inputBorder),
      focusedBorder: _fieldBorder(sizes, AppColors.primary, width: AppBorder.focus),
      errorBorder: _fieldBorder(sizes, AppColors.error),
      focusedErrorBorder:
          _fieldBorder(sizes, AppColors.error, width: AppBorder.focus),
      labelStyle: text.body.copyWith(color: AppColors.body),
      hintStyle: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.muted),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),
  );
}

OutlineInputBorder _fieldBorder(Sizes sizes, Color color, {double width = AppBorder.hairline}) =>
    OutlineInputBorder(
      borderRadius: sizes.radius(AppRadius.button),
      borderSide: BorderSide(color: color, width: sizes.d(width)),
    );
