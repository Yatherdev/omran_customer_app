import 'package:flutter/widgets.dart';

import 'app_colors.dart';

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

  static const double screenPadding = s16;
  static const double blockGap = s10;
  static const double sectionPad = s9;
  static const double headGap = s7;
  static const double sheetPadH = s14;
  static const double rowPadH = s11;
  static const double rowGap = s4;
  static const double heroGap = s9;
  static const double footerPadBottom = s14;

  static const double x1 = s4;
  static const double x2 = s8;
  static const double x3 = s12;
  static const double x4 = s16;
  static const double x5 = s20;
  static const double x6 = s24;
  static const double x8 = s32;
  static const double glassGap = 24;
  static const double glassGapTight = 20;
  static const double glassGapSmall = 14;
  static const double glassPadH = 18;
  static const double glassRowPadV = 16;
  static const double glassRowPadVTight = 15;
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
  static const double mark = 4;
  static const double hintBar = 3;
  static const double sheetTop = 24;
  static const double glassHero = 34;
  static const double glassCard = 28;
  static const double glassWarranty = 26;
  static const double glassSheet = 30;
  static const double glassQuick = 20;
  static const double glassAmount = 24;
  static const double glassIconSquare = 15;
  static const double glassPill = 999;
}

abstract final class AppSize {
  static const double statusBar = 44;
  static const double header = 48;
  static const double button = 48;

  // زر الإجراء في كارت المعاينة وشيتاته: الأساسي والثانوي بنفس الطول،
  // وشريط أيام المعاينة عرضه من نفس السلم.
  static const double cta = 52;
  static const double dayChip = 74;
  static const double dayChipRow = 76;

  // شريط مراحل الطلب: ارتفاع الصف، عمود النقط، النقطة العادية والحالية،
  // وعرض خانة الحالة اللي كل الشرطات بتخلص عندها.
  static const double journeyRow = 36;
  static const double journeyDotCol = 16;
  static const double journeyDot = 8;
  static const double journeyDotCurrent = 14;
  static const double journeyStatus = 64;
  static const double iconButton = 34;
  static const double tabBar = 62;
  static const double stepBarHeight = 4;
  static const double fieldMinHeight = 58;
  static const double thumb = 58;
  static const double noteThumb = 44;
  static const double backCircle = 34;

  static const double backTap = 44;
  static const double iconSquare = 30;
  static const double rowMin = 32;
  static const double rowMax = 60;
  static const double radio = 16;
  static const double numCircle = 22;

  // شريط خطوات كارت الهينت في الرئيسية: دايرة الخطوة، عرض اللابل تحتها،
  // وسمك الشريط اللي بين الخطوتين.
  static const double stepNode = 26;
  static const double stepLabelWidth = 74;
  static const double hintBar = 6;
  static const double sheetFade = 62;
  static const double glassIconSquare = 46;
  static const double glassQuick = 58;
  static const double glassBar = 7;
  static const double glassBarThin = 4;
  static const double glassButton = 52;
  static const double glassLogo = 30;

  static const double contractColQty = 56;
  static const double contractColPercent = 34;

  // شيت المقاسات: أيقونة العنوان، صف الجدار، خانة السنتيمتر، وزر «ضيف جدار».
  static const double sheetHeadTile = 38;
  static const double sheetHeadGlyph = 20;
  static const double wallRow = 54;
  static const double measureFieldWidth = 104;
  static const double measureFieldHeight = 40;
  static const double addWallRow = 46;

  // رحلة الطلب: صف الاختيار، المسافة اللي تسيب آخر الصفوف ظاهرة تحت
  // الزرار الثابت، وأقصى عرض للمحتوى على التابلت.
  static const double choiceRow = 46;
  static const double flowFooterInset = 88;
  static const double flowContentMaxWidth = 720;

  // عداد الأسئلة: دايرة الزرار، خانة الرقم جنبه، ورأس السؤال في الورقة.
  static const double counterButton = 26;
  static const double counterSlot = 34;
  static const double questionHead = 48;
  static const double questionSheetRoom = 556;

  // شاشة «استلمنا طلبك»: هامش جانبي للكارت، والمسافة بين العنوان والكارت.
  static const double receiptPadH = 26;
  static const double receiptHeadGap = 76;

  // علامة الاختيار: النقطة الداخلية، ومساحة خانة القيمة في آخر الحقل.
  static const double answerDot = 7;
  static const double fieldTrailing = 92;

  // صور المكان: مقاس المصغّرة وشارة الحذف فوقها.
  static const double spaceTileWidth = 84;
  static const double spaceTileHeight = 64;
  static const double spaceBadge = 18;
  static const double spaceBadgeGlyph = 11;
}

abstract final class AppIconSize {
  static const double xs = 12;
  static const double check = 10;
  static const double sm = 14;
  static const double md = 16;
  static const double base = 18;
  static const double lg = 20;
  static const double xl = 22;
  static const double xxl = 24;
  static const double xxxl = 28;
  static const double action = 34;
  static const double display = 48;
  static const double addWall = 17;
  static const double fieldClose = 17;
}

abstract final class AppBorder {
  static const double hairline = 1;
  static const double focus = 1.5;
  static const double strong = 2;
  static const double mark = 1.6;
}

abstract final class AppShadow {
  static const List<BoxShadow> card = [
    BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> cardRaised = [
    BoxShadow(color: AppColors.shadow, blurRadius: 18, offset: Offset(0, 8)),
  ];
  /// الشيت اللي بيطلع من تحت: ظل أوسع من الكارت العادي.
  static const List<BoxShadow> sheet = [
    BoxShadow(color: AppColors.shadowSheet, blurRadius: 34, offset: Offset(0, 18)),
  ];
  static const List<BoxShadow> segmented = [
    BoxShadow(color: AppColors.shadowSegmented, blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> shell = [
    BoxShadow(color: AppColors.shadowShell, blurRadius: 28, offset: Offset(0, 10)),
  ];
  static const List<BoxShadow> glassHero = [
    BoxShadow(color: AppColors.glassHeroShadow, blurRadius: 46, spreadRadius: -18, offset: Offset(0, 26)),
    BoxShadow(color: AppColors.glassHeroShadowSoft, blurRadius: 16, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> glassCard = [
    BoxShadow(color: AppColors.glassShadow, blurRadius: 30, spreadRadius: -10, offset: Offset(0, 14)),
    BoxShadow(color: AppColors.glassShadowFaint, blurRadius: 6, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> glassSheet = [
    BoxShadow(color: AppColors.glassShadowSheet, blurRadius: 46, spreadRadius: -18, offset: Offset(0, 26)),
    BoxShadow(color: AppColors.glassHeroShadowSoft, blurRadius: 16, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> glassWarranty = [
    BoxShadow(color: AppColors.glassShadowWarranty, blurRadius: 24, spreadRadius: -16, offset: Offset(0, 10)),
  ];
  static const List<BoxShadow> glassQuick = [
    BoxShadow(color: AppColors.glassShadowQuick, blurRadius: 24, spreadRadius: -12, offset: Offset(0, 12)),
  ];
  static const List<BoxShadow> glassButton = [
    BoxShadow(color: AppColors.glassButtonShadow, blurRadius: 30, spreadRadius: -14, offset: Offset(0, 16)),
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

abstract final class AppTimeout {
  static const Duration short = Duration(seconds: 15);
  static const Duration base = Duration(seconds: 20);
  static const Duration long = Duration(seconds: 40);
}
