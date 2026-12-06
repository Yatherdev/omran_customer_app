/// Omran spacing scale (4dp grid) and shape radii.
/// Source: docs/spec/02_DESIGN_PROMPT.md section 4.
abstract final class AppSpacing {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;

  /// Screen horizontal padding.
  static const double screenPadding = x4;
}

abstract final class AppRadius {
  static const double card = 16;
  static const double tile = 12;
  static const double chip = 999;
  static const double button = 14;
  static const double sheetTop = 24;
}
