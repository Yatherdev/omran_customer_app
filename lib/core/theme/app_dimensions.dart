import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Every length in the app, in design units. A screen never writes a number.
///
/// The names carry their design value, so a screen that reads `AppSpace.s8`
/// renders exactly the 8dp it renders today. [Sizes.d] multiplies them for the
/// phone in hand.
abstract final class AppSpace {
  static const double s1 = 1;
  static const double s2 = 2;
  static const double s3 = 3;
  static const double s4 = 4;
  static const double s5 = 5;
  static const double s6 = 6;
  static const double s7 = 7;
  static const double s8 = 8;
  static const double s9 = 9;
  static const double s10 = 10;
  static const double s11 = 11;
  static const double s12 = 12;
  static const double s13 = 13;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s18 = 18;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s28 = 28;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;

  /// Roles the shared widgets read.
  static const double screenPadding = s16;
  static const double blockGap = s10;
  static const double sectionPad = s9;
  static const double headGap = s7;
  static const double sheetPadH = s14;
  static const double rowPadH = s11;
  static const double rowGap = s4;
  static const double heroGap = s9;
  static const double footerPadBottom = s14;

  // Old names, same values. Removed when the last screen moves to sN.
  static const double x1 = s4;
  static const double x2 = s8;
  static const double x3 = s12;
  static const double x4 = s16;
  static const double x5 = s20;
  static const double x6 = s24;
  static const double x8 = s32;
}

abstract final class AppRadius {
  static const double card = 16;
  static const double button = 16;
  static const double field = 16;
  static const double control = 14;
  static const double banner = 12;
  static const double tile = 12;
  static const double stat = 14;
  static const double noteCard = 14;
  static const double chip = 20;
  static const double chipSquare = 12;
  static const double pill = 999;
  static const double thumb = 11;
  static const double noteThumb = 10;
  static const double iconSquare = 9;
  static const double row = 10;
  static const double sheetTop = 24;
}

abstract final class AppSize {
  static const double statusBar = 44;
  static const double header = 48;
  static const double button = 48;
  static const double iconButton = 34;
  static const double tabBar = 62;
  static const double stepBarHeight = 4;
  static const double fieldMinHeight = 58;
  static const double thumb = 58;
  static const double noteThumb = 44;
  static const double backCircle = 34;
  static const double iconSquare = 30;
  static const double rowMin = 32;
  static const double rowMax = 60;
  static const double radio = 16;
  static const double numCircle = 22;
  static const double sheetFade = 62;
}

abstract final class AppIconSize {
  static const double xs = 12;
  static const double sm = 14;
  static const double md = 16;
  static const double base = 18;
  static const double lg = 20;
  static const double xl = 22;
  static const double xxl = 24;
  static const double xxxl = 28;
  static const double action = 34;
  static const double display = 48;
}

abstract final class AppBorder {
  static const double hairline = 1;
  static const double focus = 1.5;
  static const double strong = 2;
}

/// Cards carry a border, not a shadow. Only the shell, sheets and the floating
/// card carry one.
abstract final class AppShadow {
  static const List<BoxShadow> card = [
    BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> cardRaised = [
    BoxShadow(color: AppColors.shadow, blurRadius: 18, offset: Offset(0, 8)),
  ];
  static const List<BoxShadow> segmented = [
    BoxShadow(color: AppColors.shadowSegmented, blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> shell = [
    BoxShadow(color: AppColors.shadowShell, blurRadius: 28, offset: Offset(0, 10)),
  ];
}

abstract final class AppDuration {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration long = Duration(milliseconds: 800);
  static const Duration reveal = Duration(milliseconds: 1600);
  static const Duration toast = Duration(milliseconds: 3200);
}

/// Network waits. Time is not a screen size, so these never scale.
abstract final class AppTimeout {
  static const Duration short = Duration(seconds: 15);
  static const Duration base = Duration(seconds: 20);
  static const Duration long = Duration(seconds: 40);
}
