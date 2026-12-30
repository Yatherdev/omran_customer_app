import 'package:flutter/widgets.dart';

abstract final class AppColors {
  static const Color page = Color(0xFFF0EDE9);
  static const Color surface = Color(0xFFFCFBF9);
  static const Color cardTop = Color(0xFFF7F4F0);
  static const Color cardBottom = Color(0xFFE9E2DA);
  static const Color cardBorder = Color(0xFF4E3423);
  static const Color hairline = Color(0xFFE0D8CF);
  static const Color inputFill = Color(0xFFF2EEE9);
  static const Color inputBorder = Color(0xFFDDD5CA);
  static const Color dividerSoft = Color(0xFFEFE9E0);
  static const Color skeleton = Color(0xFFE8E2D9);

  static const Color heading = Color(0xFF2A1D14);
  static const Color body = Color(0xFF4E4034);
  static const Color muted = Color(0xFF655548);
  static const Color fieldLabel = Color(0xFF7A6B5E);
  static const Color faint = Color(0xFF8A7C6F);
  static const Color disabledText = Color(0xFFA79A8C);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onAccent = Color(0xFFF6EEE0);

  static const Color primary = Color(0xFF4E3423);
  static const Color accent = Color(0xFF7C5530);
  static const Color accentPressed = Color(0xFF3E2917);
  static const Color accentSoft = Color(0xFFF7F2EB);
  static const Color brandOrange = Color(0xFFC8742C);

  /// حبر العلامة: نفس لون اللوجو في ملفات الـSVG (#2B1A12).
  static const Color brandInk = Color(0xFF2B1A12);
  static const Color brass = Color(0xFFB08D57);
  static const Color labelSection = Color(0xFF7A5A2E);
  static const Color membershipCardTop = Color(0xFFFCF7EF);
  static const Color membershipCardBottom = Color(0xFFF1E4D2);
  static const Color openOrderGlass = Color(0xADC8742C);
  static const Color openOrderInk = Color(0xFFF5EFE6);

  /// شريط التلاشي (dstIn): الأبيض الكامل بيسيب المحتوى، والشفاف بيمسحه.
  static const Color fadeMaskOpaque = Color(0xFFFFFFFF);
  static const Color fadeMaskClear = Color(0x00FFFFFF);
  static const Color heroGradientStart = primary;
  static const Color heroGradientEnd = accent;

  static const Color success = Color(0xFF3F6B4A);
  static const Color successTint = Color(0xFFE8EFE8);
  static const Color successBg = Color(0xFFF2F7F3);
  static const Color successBorder = Color(0xFFCFE0D3);
  static const Color warning = Color(0xFF8A5A12);
  static const Color warningTint = Color(0xFFF7EDDA);
  static const Color warm = Color(0xFF8A5207);
  static const Color warmBg = Color(0xFFFFF7E8);
  static const Color warmBorder = Color(0xFFE9D6B8);
  static const Color error = Color(0xFFA8402A);
  static const Color errorTint = Color(0xFFF8E8E3);
  static const Color errorBorder = Color(0xFFEFD9D2);
  static const Color danger = Color(0xFF8C3A2B);
  static const Color dangerBg = Color(0xFFFCF1EE);
  static const Color dangerBorder = Color(0xFFE7C9C1);
  static const Color approvedTint = Color(0xFFFBF1E7);
  static const Color approvedBorder = Color(0xFFEFDCC8);

  static const Color ctaTop = Color(0xFF6B4A32);
  static const Color ctaBottom = primary;
  static const Color ctaSoft = Color(0xFFFBF6EE);
  static const Color ctaBorder = Color(0xFFDCC9B2);
  static const Color stepTint = Color(0xFFF4EDE2);
  static const Color fastestChipBg = Color(0xFFF4EEDF);

  static const Color navIdle = Color(0xFF6E5F51);
  static const Color navActive = Color(0xFF4E3423);

  static const Color scrim = Color(0x991A140F);
  static const Color shadow = Color(0x1A2A1D14);
  static const Color shadowSegmented = Color(0x142A1D14);
  static const Color shadowShell = Color(0x292A1D14);
  static const Color shadowSheet = Color(0x3D2A1D14);
  static const Color badge = Color(0xD12A1D14);
  static const Color dash = Color(0xFFCFC2B2);
  static const Color dashedBorder = Color(0xFFC9BEB2);
  static const Color quietLine = Color(0xFFD8CFC3);
  static const Color iconSquareBorder = Color(0xFFE7DFD4);
  static const Color stepTrack = Color(0xFFE3DCD3);
  static const Color stepDone = Color(0xFFB08A62);
  static const Color thumbFill1 = Color(0xFFE3D8C9);
  static const Color thumbFill2 = Color(0xFFDCCFBD);
  static const Color cameraSurface = Color(0xFF2A1D14);
  static const Color socialFacebook = Color(0xFF1877F2);
  static const Color proofCloseBg = Color(0x992A1D14);
  static const Color signatureBg = Color(0x99FCFBF9);
  static const Color thumbUploadBg = Color(0x99FFFFFF);
  static const Color authNoticeBg = Color(0xE61A120C);
  static const Color openOrderShadow = Color(0x33000000);
  static const Color heroScrimTop = Color(0xB32B1A12);
  static const Color heroScrimMiddle = Color(0x552B1A12);
  static const Color heroScrimBottom = Color(0xCC2B1A12);
  static const Color ticketShadowLarge = Color(0x6B3A2618);
  static const Color ticketShadowSmall = Color(0x0D3A2618);
  static const Color sentBadgeShadow = Color(0xB249311F);
  static const Color productionCurrentBorder = Color(0xFFF0E2D2);

  // نظام الشكل: خلفية دافية بتدرّج، تدرّجات الصور، وألوان دالّة للبادجات.
  static const Color canvasTop = Color(0xFFFDF8F0);
  static const Color canvasBottom = Color(0xFFF5E8D7);

  /// دافي أفتح من الـ amber — بداية قوس عدّاد الأيام.
  /// مسار الدايرة الفاضي — فاتح وواضح.
  static const Color ringTrack = Color(0xFFF3EBDD);
  static const Color amberSoft = Color(0xFFE3A05A);
  static const Color amber = Color(0xFFC8742C);
  static const Color amberTint = Color(0xFFFBEFE1);
  static const Color amberDeep = Color(0xFF9A5518);
  static const Color greenTint = Color(0xFFE9F2EA);
  static const Color redTint = Color(0xFFFBEBE6);
  static const Color heroFallbackTop = Color(0xFFF3E2CA);
  static const Color heroFallbackBottom = Color(0xFFE4C6A0);
  static const Color heroFadeTop = Color(0x002A1608);
  static const Color heroFadeBottom = Color(0xD92A1608);
  static const Color chipOnImage = Color(0x33FFFFFF);

  // ورقة التنفيذ والدفعات والمرحلة: أرضية كريمية فاتحة وكروت بيضا ناصعة
  // فوقها، فالكارت بيفصل نفسه بالفرق ده مش بحدود تقيلة.
  static const Color canvas = Color(0xFFF7F3EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardLift = Color(0x0F2A1D14);
  static const Color barTrack = Color(0xFFEDE5D9);

  static const Color oak = Color(0xFF6B4528);
  static const Color oakMid = Color(0xFF8A5B38);
  static const Color oakHighlight = Color(0xFFC9A27A);

  static const Color oak100 = page;
  static const Color oak200 = inputFill;
  static const Color oak300 = hairline;
  static const Color oak400 = Color(0xFFD9D0C4);
  static const Color oak500 = muted;
  static const Color oak600 = body;
  static const Color oak700 = primary;
  static const Color oak800 = Color(0xFF3A2C22);
  static const Color oak900 = heading;

  static const Color sage100 = successTint;
  static const Color sage200 = Color(0xFFDDE7DE);
  static const Color sage300 = Color(0xFFC9D8CB);
  static const Color sage400 = Color(0xFFAEC6B4);
  static const Color sage500 = Color(0xFF8FAF99);
  static const Color sage600 = Color(0xFF6E9478);
  static const Color sage700 = success;
  static const Color sage800 = Color(0xFF35593D);
  static const Color sage900 = Color(0xFF2A4530);

  static const Color clay100 = errorTint;
  static const Color clay200 = errorBorder;
  static const Color clay300 = Color(0xFFE2BCAE);
  static const Color clay400 = Color(0xFFD69C8B);
  static const Color clay500 = Color(0xFFC9806B);
  static const Color clay600 = Color(0xFFB35F4B);
  static const Color clay700 = error;
  static const Color clay800 = Color(0xFF8A341F);
  static const Color clay900 = Color(0xFF5C2415);

  static const Color white = Color(0xFFFFFFFF);
  static const Color ground = page;
  static const Color paper = white;
  static const Color paperAlt = surface;
  static const Color background = page;
  static const Color chip = cardTop;
  static const Color softChip = inputFill;
  static const Color ink = heading;
  static const Color ink2 = fieldLabel;
  static const Color ink3 = faint;
  static const Color deepText = heading;
  static const Color textBrown = primary;
  static const Color buttonBrown = primary;
  static const Color accentGold = accent;
  static const Color orange = brandOrange;
  static const Color border2 = hairline;
  static const Color divider = dividerSoft;
  static const Color rowLine = dividerSoft;
  static const Color rowBorder = dividerSoft;
  static const Color radioBorder = dash;
  static const Color rowFill = surface;
  static const Color rowFillPicked = accentSoft;
  static const Color sheetBorder = inputBorder;
  static const Color dashedLine = dashedBorder;
  static const Color dashed = dashedBorder;
  static const Color onDarkSoft = onAccent;
  static const Color quietText = fieldLabel;
  static const Color quieterText = faint;
  static const Color deepError = danger;
  static const Color deepSuccess = Color(0xFF3F6B4E);
  static const Color warningBorder = warmBorder;
  static const Color cardShadow = shadow;
  static const Color infoChipBg = inputFill;
  static const Color infoChipText = muted;
  static const Color orangeChipBg = warningTint;
  static const Color orangeChipText = warning;

  static const Color ordersTrack = Color(0xFFEAE5DD);
  static const Color ordersInk = Color(0xFF2B2520);
  static const Color ordersInkSoft = Color(0xFF6F665C);
  static const Color ordersDate = Color(0xFF7E756B);
  static const Color ordersStatus = Color(0xFF5F7A6A);
  static const Color ordersChevron = Color(0xFFA9A199);

  static const Color surfaceCanvasDeep = Color(0xFFE7E1D8);
  static const Color surfaceCard = Color(0xFFFCFBF9);
  static const Color textPrimary = Color(0xFF241F1B);
  static const Color textSecondary = Color(0xFF5B5148);
  static const Color textMuted = Color(0xFF8C8177);
  static const Color borderDashed = Color(0xFFD8CFC4);
  static const Color brandWalnut = Color(0xFF6E4A30);
  static const Color brandWalnutDeep = Color(0xFF49311F);
  static const Color onBrand = Color(0xFFFBF7F1);
  static const Color receiptStepBorder = Color(0xFFDED4C8);

  static const Color glassPageTop = Color(0xFFFDFAF4);
  static const Color glassPageMid = Color(0xFFF8F2E8);
  static const Color glassPageBottom = Color(0xFFF3EADA);
  static const Color glassWashTop = Color(0xFFFFF7E9);
  static const Color glassWashBottom = Color(0xFFFBEAD5);

  static const Color glassHeroTop = Color(0xFFFFFEFB);
  static const Color glassHeroMid1 = Color(0xFFFEF8EE);
  static const Color glassHeroMid2 = Color(0xFFFCEDD9);
  static const Color glassHeroBottom = Color(0xFFF8E1C2);
  static const Color glassHeroBorder = Color(0xBFFFFFFF);
  static const Color glassHeroGlow = Color(0xCCFFFFFF);
  static const Color glassHeroShadow = Color(0x3D4E3423);
  static const Color glassHeroShadowSoft = Color(0x0D4E3423);

  static const Color glassCard = Color(0xBFFFFFFF);
  static const Color glassCardStrong = Color(0xD1FFFFFF);
  static const Color glassCardSoft = Color(0xB8FFFFFF);
  static const Color glassBorder = Color(0xF2FFFFFF);
  static const Color glassShadow = Color(0x1A4E3423);
  static const Color glassShadowFaint = Color(0x084E3423);
  static const Color glassShadowSheet = Color(0x384E3423);
  static const Color glassShadowWarranty = Color(0x594E3423);
  static const Color glassShadowQuick = Color(0x294E3423);

  static const Color glassInk = Color(0xFF2A1D14);
  static const Color glassLabel = Color(0xFF8A7460);
  static const Color glassFaint = Color(0xFF9A8A76);
  static const Color glassMeta = Color(0xFFA08D79);
  static const Color glassSoft = Color(0xFF8B7A6B);
  static const Color glassWarm = Color(0xFF8A5A22);
  static const Color glassWarmBright = Color(0xFFB4671F);
  static const Color glassGold = Color(0xFFA8865F);
  static const Color glassLink = Color(0xFF8A6A3E);
  static const Color glassQuickLabel = Color(0xFF6B5B4A);

  static const Color glassIconFill = Color(0xFFFAF1E3);
  static const Color glassIconStroke = Color(0xFF8A5A22);
  static const Color glassTrack = Color(0xCCFFFFFF);
  static const Color glassTrackSoft = Color(0x99E0D8CF);
  static const Color glassLine = Color(0xA6E0D8CF);
  static const Color glassLineFaint = Color(0x99E0D8CF);
  static const Color glassBarStart = Color(0xFFC8742C);
  static const Color glassBarEnd = Color(0xFF8A5A22);

  static const Color glassAmountTop = Color(0xFFFFFCF6);
  static const Color glassAmountMid = Color(0xFFFDEFDC);
  static const Color glassAmountBottom = Color(0xFFF8E0C0);
  static const Color glassPerforation = Color(0xFFD9C9B0);
  static const Color glassChipFill = Color(0xB3FFFFFF);
  static const Color glassChipLine = Color(0x33C8742C);
  static const Color glassOkFill = Color(0xF2EDF3EC);
  static const Color glassOkLine = Color(0x2E3F6B4A);
  static const Color glassButtonInk = Color(0xFFFCF7EF);
  static const Color glassButtonLine = Color(0x8C4E3423);
  static const Color glassButtonFill = Color(0x80FFFFFF);
  static const Color glassButtonShadow = Color(0x8C4E3423);

  // ألوان الأعلام في مفتاح اللغة — بيانات علم، مش ألوان تصميم.
  static const Color flagEgRed = Color(0xFFCE1126);
  static const Color flagEgWhite = Color(0xFFF6F6F4);
  static const Color flagEgBlack = Color(0xFF141414);
  static const Color flagEgGold = Color(0xFFC09300);
  static const Color flagUsRed = Color(0xFFB22234);
  static const Color flagUsWhite = Color(0xFFFFFFFF);
  static const Color flagUsBlue = Color(0xFF3C3B6E);
}
