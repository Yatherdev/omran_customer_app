/// Strings for the auth screens. No Arabic literal belongs in a widget.
library;

import '../l10n/app_localizations.dart';

abstract final class AuthStrings {
  // login
  static const loginTitle = 'مرحبًا بعودتك!';
  static const tabEmail = 'إيميل';
  static const fieldEmail = 'الإيميل';
  static const fieldEmailHint = 'إيميلك';
  static const fieldPassword = 'كلمة السر';
  static const fieldPasswordHint = 'كلمة السر';
  static const actionForgot = 'نسيت كلمة السر؟';
  static const actionShow = 'إظهار';
  static const actionHide = 'إخفاء';
  static const ctaLogin = 'دخول';
  static const dividerOr = 'أو';
  static const footerNoAccount = 'معندكش حساب؟';
  static const footerSignup = 'اعمل حساب';


  // signup
  static const signupTitle = 'أهلاً بيك في عمران';
  static const fieldName = 'الاسم';
  static const fieldNameHint = 'الاسم اللي تحب نناديك بيه';
  static const fieldPasswordHintSignup = 'كلمة السر من ٨ أحرف';
  static const passwordHintDots = '••••••••';
  static const confirmPasswordHint = 'اكتب كلمة السر تاني';
  static const rulePassword = '٨ أحرف على الأقل';
  static const ctaSignup = 'إنشاء الحساب';
  static const footerHaveAccount = 'عندك حساب؟';
  static const footerLogin = 'سجّل دخول';
  static const termsPrefix = 'بإنشاء الحساب أنت موافق على';
  static const termsTerms = 'شروط الاستخدام';
  static const termsAnd = 'و';
  static const termsPrivacy = 'سياسة الخصوصية';

  // forgot password
  static const forgotTitle = 'نسيت كلمة السر؟';
  static const forgotSub =
      'اكتب الإيميل اللي سجّلت بيه وهنبعتلك رابط ترجع بيه لحسابك.';
  static const forgotCta = 'ابعت رابط الاستعادة';
  static const forgotCtaSent = 'اتبعت';
  static const forgotNote = 'الرابط صالح ٣٠ دقيقة ولمرة واحدة.';
  static const forgotNoteSent = 'بعتنالك رابط على';

  // confirm email
  static const confirmTitle = 'أكّد إيميلك';
  static const confirmSubPrefix = 'بعتنالك كود ٦ أرقام على';
  static const confirmResendIn = 'إعادة الإرسال بعد';
  static const confirmResend = 'إعادة إرسال الكود';
  static const confirmChange = 'غيّر الإيميل';
  static const confirmCta = 'تأكيد';
  static const confirmNote = 'لو الكود مش واصل، بص في مجلد الإعلانات الأول.';
  static const confirmIncomplete = 'أدخل الكود كاملًا';

  // reset password
  static const resetTitle = 'كلمة السر جديد';
  static const resetSub = 'اختار كلمة السر جديد، وهتسجّل دخول تلقائيًا بعد الحفظ.';
  static const resetFieldNew = 'كلمة السر الجديد';
  static const resetFieldConfirm = 'تأكيد كلمة السر';
  static const resetRule = '٨ أحرف على الأقل، وفيه حرف كبير ورقم';
  static const resetCta = 'احفظ كلمة السر';
  static const resetCtaRecover = 'ابعت رابط جديد';

  // field validation
  static const vEmailEmpty = 'اكتب إيميلك';
  static const vEmailInvalid = 'الإيميل مش مظبوط — اتأكد من الصيغة.';
  static const vEmailMalformed = 'الإيميل ده مش صحيح';
  static const vPasswordEmpty = 'اكتب كلمة السر';
  static const vNameEmpty = 'اكتب اسمك';
  static const vNameShort = 'الاسم قصير جدًا';
  static const vPasswordChoose = 'اختار كلمة السر';
  static const vPasswordShort = 'كلمة السر لازم ٨ أحرف على الأقل';
  static const vPasswordWeak =
      'كلمة السر لازم ٨ حروف على الأقل، وفيها رقم أو رمز';
  static const vConfirmEmpty = 'أكّد كلمة السر';
  static const vPasswordsDiffer = 'كلمة السرين مش زي بعض';

  // server errors
  static const eBadCredentials =
      'بيانات الدخول مش صحيحة. راجع الإيميل وكلمة السر';
  static const eEmailNotConfirmed =
      'الإيميل ده لسه مش متأكد منه. بعتنالك كود جديد';
  static const eRateLimit = 'محاولات كتير. استنى شوية وجرب تاني';
  static const eOffline = 'مفيش اتصال بالإنترنت. جرب تاني';
  static const eUnknown = 'حصلت مشكلة. جرب تاني';
  static const eEmailRegistered = 'الإيميل ده مسجل قبل كده. سجّل دخول';
  static const eWeakPassword = 'كلمة السر ضعيف. جرب كلمة السر أقوى';
  static const eForgotSentOn = 'بعتنالك رابط على';
  static const eNoSuchEmail = 'مفيش إيميل بالعنوان ده';
  static const eSendLater = 'استنى شوية قبل ما تبعت تاني';
  static const eSendFailed = 'مش قادرين نبعت الإيميل دلوقتي. جرب تاني';
  static const eWrongCode = 'الكود غلط. جرب تاني';
  static const eCodeExpired = 'الكود انتهت صلاحيته. اطلب كود جديد';
  static const eTooManyOtp = 'محاولات كتير. استنى دقيقة وجرب تاني';
  static const eLinkExpired = 'الرابط انتهت صلاحيته. اطلب رابط جديد';
  static const ePasswordRejected = 'كلمة السر مرفوض. جرب كلمة السر تاني';
  static const eSamePassword = 'كلمة السر الجديد لازم يختلف عن القديم';
  static const eSessionEnded = 'انتهت الجلسة. سجّل دخول تاني';
  static const eProviderOff =
      'تسجيل الدخول بجوجل مش متاح دلوقتي. استخدم بريدك وكلمة السر';

  // headlines
  static const loginHeadline1 = 'خلي بيتك يبقى';
  static const loginHeadline2 = 'على مزاجك';
  static const loginSubtitle = 'ادخل عشان تتابع طلباتك وتفاصيل شغلك';
  static const signupHeadline1 = 'سجّل حسابك';
  static const signupHeadline2 = 'في دقيقة';
  static const signupSubtitle = 'الاسم والإيميل وكلمة سر، وخلاص';
  static const confirmHeadline1 = 'اكتب الكود';
  static const confirmHeadline2 = 'اللي وصلك';
  static const confirmSubtitle = 'بعتنالك ٦ أرقام على إيميلك';
  static const forgotHeadline1 = 'نسيت كلمة السر؟';
  static const forgotHeadline2 = 'هنرجّعها لك';
  static const forgotSubtitle = 'اكتب إيميلك وهنبعتلك كود تغيير';
  static const resetHeadline1 = 'كلمة سر جديدة';
  static const resetHeadline2 = 'خليها قوية';
  static const resetSubtitle = 'لازم 8 حروف على الأقل، وفيها رقم أو رمز';

  // tagline (login + signup only)
  static const taglineLine1 = 'أثاث بيتعمل على مقاسك';
  static const taglineLine2 = 'وصنعة تفضل معاك سنين';

  // forgot tagline (under the lockup)
  static const forgotTagline1 = 'استرجاع آمن وسريع';
  static const forgotTagline2 = 'كود التغيير بيوصلك على إيميلك';

  // field labels, buttons, footers
  static const emailLabel = 'الإيميل';
  static const passwordLabel = 'كلمة السر';
  static const forgotPasswordLink = 'نسيت كلمة السر؟';
  static const loginButton = 'دخول';
  static const noAccountLine = 'معندكش حساب؟';
  static const signupLink = 'اعمل حساب';
  static const nameLabel = 'الاسم';
  static const signupButton = 'اعمل حساب';
  static const signupTermsNote =
      'بإنشاء الحساب أنت موافق على شروط الاستخدام وسياسة الخصوصية';
  static const haveAccountLine = 'عندك حساب؟';
  static const loginLink = 'سجّل دخول';
  static const sendCodeButton = 'ابعت رابط الاستعادة';
  static const rememberedItLine = 'افتكرتها؟';
  static const resendWaiting = 'مبعتناش الكود؟ ابعت تاني بعد';
  static const resendNow = 'ابعت تاني';
  static const confirmButton = 'تأكيد';
  static const changeEmail = 'تغيير الإيميل';
  static const newPasswordLabel = 'كلمة السر الجديدة';
  static const confirmPasswordLabel = 'تأكيد كلمة السر';
  static const passwordRule = 'لازم 8 حروف على الأقل، وفيها رقم أو رمز';
  static const savePasswordButton = 'احفظ كلمة السر';
  static const resetAfterSaveNote = 'هترجع تسجل دخول بعد الحفظ';
  // success screen
  static const successHeadline1 = 'حسابك اتعمل';
  static const successHeadline2 = 'أهلاً بيك في عمران';
  static const successSubtitle = 'تقدر تتابع طلباتك وتفاصيل شغلك من هنا';
  static const successEmailLabel = 'الإيميل';
  static const successStateLabel = 'حالة الحساب';
  static const successStateValue = 'مفعّل';
  static const openAppButton = 'افتح التطبيق';

}

/// فحص الإيميل في شاشات الدخول والتسجيل والنسيان. نفس الفحص في التلاتة.
/// فاضي → رسالة الفراغ، وصيغة غلط → رسالة الصيغة (بدل ما تتبعت للسيرفر
/// وترجع برسالة عامة).
final RegExp _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$');

String? emailFieldError(String value, {AppLocalizations? l10n}) {
  final v = value.trim();
  if (v.isEmpty) return l10n?.authVEmailEmpty ?? AuthStrings.vEmailEmpty;
  if (!_emailPattern.hasMatch(v)) {
    return l10n?.authVEmailInvalid ?? AuthStrings.vEmailInvalid;
  }
  return null;
}


/// قاعدة كلمة السر الواحدة في التطبيق كله (نفس نص AuthStrings.passwordRule):
/// ٨ حروف على الأقل، وفيها رقم أو رمز.
bool passwordRuleOk(String value) =>
    value.length >= 8 && RegExp(r'[^A-Za-z\u0600-\u06FF]').hasMatch(value);
