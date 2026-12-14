// Design tokens for the Omran customer app.
// Every value here was read from the approved design CSS, not invented.
// Do not add values to a screen. If something is missing, add it here first.

import 'package:flutter/material.dart';

import '../presentation/theme/colors.dart' as palette;

/// Colours. Names match the design file.
/// Values live in lib/presentation/theme/colors.dart — this class only maps
/// the design-file names onto that palette.
abstract final class AppColors {
  static const ground = palette.AppColors.page;
  static const paper = palette.AppColors.white;
  static const paperAlt = palette.AppColors.surface;
  static const chip = palette.AppColors.cardTop;
  static const ink = palette.AppColors.heading;
  static const ink2 = palette.AppColors.fieldLabel;
  static const ink3 = palette.AppColors.faint;
  static const border = palette.AppColors.inputBorder;
  static const border2 = palette.AppColors.hairline;
  static const divider = palette.AppColors.dividerSoft;
  static const accent = palette.AppColors.primary;
  static const onAccent = palette.AppColors.onAccent;
  static const accentSoft = palette.AppColors.accentSoft;
  static const orange = palette.AppColors.brandOrange;
  static const brass = palette.AppColors.brass;
  static const danger = palette.AppColors.danger;
  static const dangerBg = palette.AppColors.dangerBg;
  static const dangerBorder = palette.AppColors.dangerBorder;
  static const warm = palette.AppColors.warm;
  static const warmBg = palette.AppColors.warmBg;
  static const warmBorder = palette.AppColors.warmBorder;
  static const success = palette.AppColors.success;
  static const successBg = palette.AppColors.successBg;
  static const successBorder = palette.AppColors.successBorder;
  static const skeleton = palette.AppColors.skeleton;
  static const stepTrack = palette.AppColors.stepTrack;
  static const stepDone = palette.AppColors.stepDone;
  static const dashed = palette.AppColors.dashedBorder;
  static const thumbFill1 = palette.AppColors.thumbFill1;
  static const thumbFill2 = palette.AppColors.thumbFill2;
  static const badge = palette.AppColors.badge;
  static const iconSquareBorder = palette.AppColors.iconSquareBorder;
  static const rowBorder = palette.AppColors.dividerSoft; // حدّ الصف العادي = divider
  static const radioBorder = palette.AppColors.dash; // حدّ الدايرة قبل الاختيار
  static const rowFill = palette.AppColors.surface; // خلفية الصف العادي = paperAlt
  static const rowFillPicked = palette.AppColors.accentSoft; // خلفية الصف المختار

  // طلباتي — قائمة الطلبات: محايدات معتمدة من الريندر.
  static const ordersTrack = Color(0xFFEAE5DD); // مسار شريط التابات
  static const ordersInk = Color(0xFF2B2520); // العنوان + اسم الطلب
  static const ordersInkSoft = Color(0xFF6F665C); // نص التاب غير المختار
  static const ordersDate = Color(0xFF7E756B); // التاريخ
  static const ordersStatus = Color(0xFF5F7A6A); // نقطة ونص الحالة
  static const ordersChevron = Color(0xFFA9A199); // السهم

  // استلمنا طلبك — الإيصال.
  static const surfaceCanvasDeep = Color(0xFFE7E1D8); // خلفية الشاشة + دوائر الفاصل
  static const surfaceCard = Color(0xFFFCFBF9); // الكارت
  static const textPrimary = Color(0xFF241F1B); // العناوين والقيم
  static const textSecondary = Color(0xFF5B5148); // السطر التوضيحي
  static const textMuted = Color(0xFF8C8177); // الليبلات والتفاصيل
  static const borderDashed = Color(0xFFD8CFC4); // الفاصل المقطوع
  static const brandWalnut = Color(0xFF6E4A30); // الشارة والزرار وحلقة الصح
  static const brandWalnutDeep = Color(0xFF49311F); // رقم الطلب
  static const onBrand = Color(0xFFFBF7F1); // الصح والنص على الزرار
}

/// Type scale. Family is IBM Plex Sans Arabic, bundled in assets/fonts.
abstract final class AppType {
  // The repo already bundles NotoSansArabic (assets/fonts, 400/500/700), so the
  // kit uses it and needs no new font files. To switch to IBM Plex Sans Arabic,
  // add the files and change this one constant: nothing else references a family.
  static const family = 'NotoSansArabic';

  static const display = TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.6);
  static const hero = TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.35, letterSpacing: -0.3);
  static const title = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3);
  static const body = TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.5);
  static const bodyStrong = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.5);
  static const fieldValue = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4);
  static const button = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.2);
  static const buttonSecondary = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.2);
  static const label = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.4);
  static const caption = TextStyle(fontSize: 11, fontWeight: FontWeight.w400, height: 1.5);
  static const tiny = TextStyle(fontSize: 10, fontWeight: FontWeight.w400, height: 1.4);
  static const pill = TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, height: 1.2);
  static const section = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.4);
  static const heroSmall = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400, height: 1.55, color: AppColors.ink2);
  static const dropLabel = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.2);
  static const chipLabel = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.2);
  static const headerSub = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400, height: 1.4, color: AppColors.ink2);
  static const sectionCardTitle = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.35);
  static const sectionCardCaption = TextStyle(fontSize: 9, fontWeight: FontWeight.w400, height: 1.4, color: AppColors.ink2);
  static const summaryEdit = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.4, color: AppColors.accent);
  static const hero17 = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.35, letterSpacing: -0.3);
  static const sectionHead = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3);
  static const numCircleText = TextStyle(fontSize: 10, fontWeight: FontWeight.w700, height: 1.2);
  static const rowLabel = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400, height: 1.3);
  static const rowLabelPicked = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.3);
}

/// Arabic-Indic digits. Every number the customer reads goes through this.
String arDigits(Object n) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((d) => digits[int.tryParse(d) ?? 0]).join();
}

/// Spacing. 4-based scale; screenPadding is the horizontal padding of every screen body.
abstract final class AppSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const screenPadding = 16.0;
  static const blockGap = 10.0;
  static const sectionPad = 9.0; // حشو فوق وتحت عنوان القسم
  static const headGap = 7.0; // المسافة بين عنوان القسم وأول صف
  static const sheetPadH = 14.0; // حشو الورقة يمين وشمال
  static const rowPadH = 11.0; // حشو الصف يمين وشمال
  static const rowGap = 4.0; // المسافة بين صف وصف
  static const heroGap = 9.0; // المسافة بين سطر التهيئة والورقة
  static const footerPadBottom = 14.0; // تحت زرار الفوتر
}

/// Corner radii.
abstract final class AppRadius {
  static const card = 16.0;
  static const button = 16.0;
  static const field = 16.0;
  static const banner = 12.0;
  static const tile = 12.0;
  static const stat = 14.0;
  static const pill = 20.0;
  static const chip = 20.0; // pill-shaped chip
  static const chipSquare = 12.0; // journey chips (.chips .c)
  static const noteCard = 14.0; // note card, level card
  static const thumb = 11.0; // 58 photo thumbnail
  static const noteThumb = 10.0; // 44 photo in a note card
  static const iconSquare = 9.0; // 30 icon square in a section card
  static const row = 10.0; // قطر صف الاختيار
}

/// Fixed component heights.
abstract final class AppSize {
  static const statusBar = 44.0;
  static const header = 48.0;
  static const button = 48.0;
  static const iconButton = 34.0;
  static const tabBar = 62.0;
  static const stepBarHeight = 4.0;
  static const fieldMinHeight = 58.0;
  static const thumb = 58.0; // photo thumbnail
  static const noteThumb = 44.0; // photo in a note card
  static const backCircle = 34.0; // header back button (.ic)
  static const iconSquare = 30.0; // section card icon
  static const rowMin = 32.0; // أقل ارتفاع لصف اختيار
  static const rowMax = 60.0; // أقصى ارتفاع لصف اختيار
  static const radio = 16.0; // دايرة الاختيار
  static const numCircle = 22.0; // دايرة رقم السؤال
  static const sheetFade = 62.0; // تلاشي آخر الورقة
}

/// Elevation. The design uses borders, not shadows, on cards.
/// Only the phone shell and modal sheets carry a shadow.
abstract final class AppShadow {
  static const shell = [
    BoxShadow(color: Color(0x292A1D14), blurRadius: 28, offset: Offset(0, 10)),
  ];
}
