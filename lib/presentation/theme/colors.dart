import 'package:flutter/widgets.dart';

/// المصدر الوحيد للألوان في التطبيق. أي لون جديد يتضاف هنا بس.
///
/// Omran color tokens — warm grey page + walnut brand theme
/// (omran-theme-ramadi-jawz). Widgets read roles/tokens, never raw hex.
abstract final class AppColors {
  // Surface roles.
  static const Color page = Color(0xFFF0EDE9);
  static const Color surface = Color(0xFFFCFBF9);
  static const Color cardTop = Color(0xFFF7F4F0);
  static const Color cardBottom = Color(0xFFE9E2DA);
  static const Color cardBorder = Color(0xFF4E3423);
  static const Color hairline = Color(0xFFE0D8CF);
  static const Color inputFill = Color(0xFFF2EEE9);

  // Text roles.
  static const Color heading = Color(0xFF2A1D14);
  static const Color body = Color(0xFF4E4034);
  static const Color muted = Color(0xFF655548);
  static const Color disabledText = Color(0xFFA79A8C);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Brand roles.
  static const Color primary = Color(0xFF4E3423);
  static const Color accent = Color(0xFF7C5530);
  static const Color brandOrange = Color(0xFFC8742C);
  static const Color labelSection = Color(0xFF7A5A2E);

  // Semantic roles.
  static const Color success = Color(0xFF3F6B4A);
  static const Color successTint = Color(0xFFE8EFE8);
  static const Color warning = Color(0xFF8A5A12);
  static const Color warningTint = Color(0xFFF7EDDA);
  static const Color error = Color(0xFFA8402A);
  static const Color errorTint = Color(0xFFF8E8E3);
  static const Color errorBorder = Color(0xFFEFD9D2);

  // Navigation roles.
  static const Color navIdle = Color(0xFF6E5F51);
  static const Color navActive = Color(0xFF4E3423);

  // Overlay roles.
  static const Color scrim = Color(0x991A140F);
  static const Color shadow = Color(0x1A2A1D14);

  // Illustration palette (locked — product art only, never UI).
  static const Color oak = Color(0xFF6B4528);
  static const Color oakMid = Color(0xFF8A5B38);
  static const Color oakHighlight = Color(0xFFC9A27A);

  // Quote sheet + journey cards. These were raw hex inside the quote palette
  // and the journey cards. Values that already had a token here are aliases,
  // not a second colour with the same number.
  static const Color rowLine = dividerSoft;
  static const Color sheetBorder = inputBorder;
  static const Color dashedLine = dash;
  static const Color quietLine = Color(0xFFD8CFC3);
  static const Color onDarkSoft = onAccent;
  static const Color quietText = fieldLabel;
  static const Color quieterText = faint;
  static const Color deepError = danger;
  static const Color deepSuccess = Color(0xFF3F6B4E);
  static const Color approvedTint = Color(0xFFFBF1E7);
  static const Color approvedBorder = Color(0xFFEFDCC8);
  static const Color warningBorder = warmBorder;

  // ---- Legacy ramps kept for existing widgets; values re-skinned ----

  // Warm neutral ramp (was oak). 100-900 light->dark.
  static const Color oak100 = page;
  static const Color oak200 = inputFill;
  static const Color oak300 = hairline;
  static const Color oak400 = Color(0xFFD9D0C4);
  static const Color oak500 = muted;
  static const Color oak600 = body;
  static const Color oak700 = primary;
  static const Color oak800 = Color(0xFF3A2C22);
  static const Color oak900 = heading;

  // Calm green ramp (was sage), anchored on success.
  static const Color sage100 = successTint;
  static const Color sage200 = Color(0xFFDDE7DE);
  static const Color sage300 = Color(0xFFC9D8CB);
  static const Color sage400 = Color(0xFFAEC6B4);
  static const Color sage500 = Color(0xFF8FAF99);
  static const Color sage600 = Color(0xFF6E9478);
  static const Color sage700 = success;
  static const Color sage800 = Color(0xFF35593D);
  static const Color sage900 = Color(0xFF2A4530);

  // Warm alert ramp (was clay), anchored on warning/error.
  static const Color clay100 = errorTint;
  static const Color clay200 = errorBorder;
  static const Color clay300 = Color(0xFFE2BCAE);
  static const Color clay400 = Color(0xFFD69C8B);
  static const Color clay500 = Color(0xFFC9806B);
  static const Color clay600 = Color(0xFFB35F4B);
  static const Color clay700 = error;
  static const Color clay800 = Color(0xFF8A341F);
  static const Color clay900 = Color(0xFF5C2415);

  // Extra values.
  static const Color white = Color(0xFFFFFFFF);
  static const Color accentGold = accent;
  static const Color buttonBrown = primary;
  static const Color textBrown = primary;
  static const Color deepText = heading;
  static const Color background = page;
  static const Color softChip = inputFill;
  static const Color border = hairline;
  static const Color infoChipBg = inputFill;
  static const Color infoChipText = muted;
  static const Color orangeChipBg = warningTint;
  static const Color orangeChipText = warning;

  // Featured/hero gradient stops (walnut brand).
  static const Color heroGradientStart = primary;
  static const Color heroGradientEnd = accent;

  // Camera screen surface (dark walnut).
  static const Color cameraSurface = Color(0xFF2A1D14);

  // Soft shadow used on cards.
  static const Color cardShadow = shadow;

  // Secondary text and auth-field roles.
  static const Color fieldLabel = Color(0xFF7A6B5E);
  static const Color faint = Color(0xFF8A7C6F);
  static const Color onAccent = Color(0xFFF6EEE0);
  static const Color accentPressed = Color(0xFF3E2917);
  static const Color inputBorder = Color(0xFFDDD5CA);
  static const Color dash = Color(0xFFCFC2B2);
  static const Color socialFacebook = Color(0xFF1877F2);

  // ---- Journey v2 design tokens (spec names, used by lib/theme) ----

  static const Color dividerSoft = Color(0xFFEFE9E0);
  static const Color accentSoft = Color(0xFFF7F2EB);
  static const Color brass = Color(0xFFB08D57);
  static const Color danger = Color(0xFF8C3A2B);
  static const Color dangerBg = Color(0xFFFCF1EE);
  static const Color dangerBorder = Color(0xFFE7C9C1);
  static const Color warm = Color(0xFF8A5207);
  static const Color warmBg = Color(0xFFFFF7E8);
  static const Color warmBorder = Color(0xFFE9D6B8);
  static const Color successBg = Color(0xFFF2F7F3);
  static const Color successBorder = Color(0xFFCFE0D3);
  static const Color skeleton = Color(0xFFE8E2D9);
  static const Color stepTrack = Color(0xFFE3DCD3);
  static const Color stepDone = Color(0xFFB08A62);
  static const Color dashedBorder = Color(0xFFC9BEB2);
  static const Color thumbFill1 = Color(0xFFE3D8C9);
  static const Color thumbFill2 = Color(0xFFDCCFBD);
  static const Color badge = Color(0xD12A1D14);
  static const Color iconSquareBorder = Color(0xFFE7DFD4);
}
