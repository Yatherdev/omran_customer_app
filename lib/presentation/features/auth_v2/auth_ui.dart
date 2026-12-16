import '../../../core/theme/theme.dart';
export 'widgets/auth_widgets.dart';


/// v7 geometry tokens (pack section 2). Every measured value on the six
/// approved auth screens lives here.
abstract final class AuthDims {
  const AuthDims._();

  // the card
  static const double cardInset = 22;
  static const double cardRadius = 28;
  static const double cardPaddingH = 20;
  static const double cardPaddingTop = 15;
  static const double cardPaddingBottom = 22;

  // the lockup, sized by height only
  static const double lockupHeight = 88;
  static const double lockupAspect = 986 / 426;
  static const double lockupClear = 0.0469;
  static const double lockupWidgetHeight = lockupHeight * (1 + 2 * lockupClear);

  // the two gaps around the lockup, per screen
  static const double markGapLogin = 8;
  static const double formGapLogin = 16;
  static const double taglineGapLogin = 32;
  

  // login-only gaps
  static const double fieldGapLogin = 20;
  static const double forgotGapLogin = 14;
  static const double buttonGapLogin = 22;
  static const double dividerGapLogin = 10;
  static const double socialGapLogin = 10;
  static const double footerGapLogin = 8;
  static const double markGapSignup = 8;
  static const double formGapSignup = 10;
  static const double taglineGapSignup = 10;
  static const double markGapForgot = 8;
  static const double formGapForgot = 10;
  static const double taglineGapForgot = 20;
  static const double markGapConfirm = 8;
  static const double formGapConfirm = 10;
  static const double markGapReset = 4;
  static const double formGapReset = 4;
  static const double topGapSuccess = 24;
  static const double markGapSuccess = 18;

  // the headline block
  static const double headlineLineGap = 11;
  static const double titleBarWidth = 40;
  static const double titleBarHeight = 4;
  static const double titleBarRadius = 2;
  static const double gapAfterHeadline = 22;
  static const double gapAfterBar = 28;

  // the tagline
  static const double taglineLineGap = 8;

  // fields and buttons — one height, one stadium radius
  static const double fieldHeight = 58;
  static const double fieldRadius = AppRadius.pill;
  static const double fieldGap = 10;
  static const double buttonHeight = 58;
  static const double buttonRadius = AppRadius.pill;

  // the OTP row
  static const double otpBoxWidth = 41.5;
  static const double otpBoxHeight = 58;
  static const double otpBoxRadius = AppRadius.control;
  static const double otpBoxGap = 9.5;

  // success
  static const double successCircle = 78;
  static const double successCheckIcon = 36;

  // the back control
  static const double backCircle = 40;
  static const double headerGap = 11;

  // chrome and widget metrics
  static const double actionBarHeight = 44;
  static const double edgeInset = 18;
  static const double glyphButton = 36;
  static const double touchTarget = 48;
  static const double socialButton = 56;
  static const double toastInset = 40;
  static const double caretWidth = 2;
  static const double caretHeight = 22;
  static const double gapXs = 9;
  static const double gapSm = 10;
  static const double cardPad = 14;
  static const double noteGap = 14;
  static const double orPad = 14;
  static const double successCheckGap = 21;
  static const double successSectionGap = 22;

  // icon sizes
  static const double iconXs = 14;
  static const double iconSm = 16;
  static const double iconMd = 18;
  static const double iconLg = 20;
  static const double iconXl = 26;
}

/// Asset paths for the v7 auth kit.
abstract final class AuthAssets {
  static const String lockupLight = 'assets/brand/omran-lockup-light.svg';
  static const String lockupLightNor =
      'assets/brand/omran-lockup-light-nor.svg';
  static const String lockupLightR = 'assets/brand/omran-lockup-light-r.svg';
}
