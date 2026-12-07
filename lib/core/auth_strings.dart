/// Every string on the five auth screens (omran-auth-prompt-v2, section 8).
/// TODO-COPY: all of these ship as written and await owner approval; the full
/// list lives in docs/MISSING_COPY.md. No Arabic literal belongs in a widget.
library;

abstract final class AuthStrings {
  // A1 login
  static const loginTitle = 'مرحبًا بعودتك!';
  static const tabPhone = 'موبايل';
  static const tabEmail = 'إيميل';
  static const tabSoon = 'قريبًا';
  static const fieldEmail = 'الإيميل';
  static const fieldEmailHint = 'إيميلك';
  static const fieldPassword = 'الباسورد';
  static const fieldPasswordHint = 'الباسورد';
  static const actionForgot = 'نسيت الباسورد؟';
  static const actionShow = 'إظهار';
  static const actionHide = 'إخفاء';
  static const ctaLogin = 'دخول';
  static const dividerOr = 'أو';
  static const footerNoAccount = 'ليس لديك حساب؟';
  static const footerSignup = 'إنشاء حساب';

  // A1 phone state (disabled)
  static const phoneLabel = 'رقم الموبايل';
  static const phoneHint = '100 123 4567';
  static const phoneCta = 'إرسال الكود';
  static const phoneNote = 'هيتفعّل الدخول بالموبايل قريب. استخدم الإيميل دلوقتي.';
  static const phoneToast = 'الدخول بالموبايل هيتفعّل قريب';

  // A2 signup
  static const signupTitle = 'أهلاً بيك في عمران';
  static const fieldName = 'الاسم';
  static const fieldNameHint = 'الاسم اللي تحب نناديك بيه';
  static const fieldPasswordHintSignup = 'باسورد من ٨ أحرف';
  static const rulePassword = '٨ أحرف على الأقل';
  static const ctaSignup = 'إنشاء الحساب';
  static const footerHaveAccount = 'عندك حساب؟';
  static const footerLogin = 'تسجيل الدخول';
  static const termsPrefix = 'بإنشاء الحساب أنت موافق على';
  static const termsTerms = 'شروط الاستخدام';
  static const termsAnd = 'و';
  static const termsPrivacy = 'سياسة الخصوصية';

  // A3 forgot
  static const forgotTitle = 'نسيت الباسورد؟';
  static const forgotSub =
      'اكتب الإيميل اللي سجّلت بيه وهنبعتلك رابط ترجع بيه لحسابك.';
  static const forgotCta = 'ابعت رابط الاستعادة';
  static const forgotCtaSent = 'اتبعت';
  static const forgotNote = 'الرابط صالح ٣٠ دقيقة ولمرة واحدة.';
  static const forgotNoteSent = 'بعتنالك رابط على';

  // A4 confirm
  static const confirmTitle = 'أكّد إيميلك';
  static const confirmSubPrefix = 'بعتنالك كود ٦ أرقام على';
  static const confirmResendIn = 'إعادة الإرسال بعد';
  static const confirmResend = 'إعادة إرسال الكود';
  static const confirmChange = 'غيّر الإيميل';
  static const confirmCta = 'تأكيد';
  static const confirmNote = 'لو الكود مش واصل، بص في مجلد الإعلانات الأول.';
  static const confirmIncomplete = 'أدخل الكود كاملًا';

  // A5 reset
  static const resetTitle = 'باسورد جديد';
  static const resetSub = 'اختار باسورد جديد، وهتسجّل دخول تلقائيًا بعد الحفظ.';
  static const resetFieldNew = 'الباسورد الجديد';
  static const resetFieldConfirm = 'تأكيد الباسورد';
  static const resetRule = '٨ أحرف على الأقل، وفيه حرف كبير ورقم';
  static const resetCta = 'احفظ الباسورد';
  static const resetCtaRecover = 'ابعت رابط جديد';

  // Validation AUTH-V*
  static const vEmailEmpty = 'اكتب إيميلك';
  static const vEmailMalformed = 'الإيميل ده مش صحيح';
  static const vPasswordEmpty = 'اكتب الباسورد';
  static const vNameEmpty = 'اكتب اسمك';
  static const vNameShort = 'الاسم قصير جدًا';
  static const vPasswordChoose = 'اختار باسورد';
  static const vPasswordShort = 'الباسورد لازم ٨ أحرف على الأقل';
  static const vPasswordWeak = 'الباسورد لازم فيه حرف كبير ورقم';
  static const vConfirmEmpty = 'أكّد الباسورد';
  static const vPasswordsDiffer = 'الباسوردين مش زي بعض';

  // Server / flow errors AUTH-*
  static const eBadCredentials =
      'بيانات الدخول مش صحيحة. راجع الإيميل والباسورد';
  static const eEmailNotConfirmed =
      'الإيميل ده لسه مش متأكد منه. بعتنالك كود جديد';
  static const eRateLimit = 'محاولات كتير. استنى شوية وجرب تاني';
  static const eOffline = 'مفيش اتصال بالإنترنت. جرب تاني';
  static const eUnknown = 'حصلت مشكلة. جرب تاني';
  static const ePhoneSoon = 'الدخول بالموبايل هيتفعّل قريب';
  static const eEmailRegistered = 'الإيميل ده مسجل قبل كده. سجّل دخول';
  static const eWeakPassword = 'الباسورد ضعيف. جرب باسورد أقوى';
  static const eForgotSentOn = 'بعتنالك رابط على';
  static const eNoSuchEmail = 'مفيش إيميل بالعنوان ده';
  static const eSendLater = 'استنى شوية قبل ما تبعت تاني';
  static const eSendFailed = 'مش قادرين نبعت الإيميل دلوقتي. جرب تاني';
  static const eWrongCode = 'الكود غلط. جرب تاني';
  static const eCodeExpired = 'الكود انتهت صلاحيته. اطلب كود جديد';
  static const eTooManyOtp = 'محاولات كتير. استنى دقيقة وجرب تاني';
  static const eLinkExpired = 'الرابط انتهت صلاحيته. اطلب رابط جديد';
  static const ePasswordRejected = 'الباسورد مرفوض. جرب باسورد تاني';
  static const eSamePassword = 'الباسورد الجديد لازم يختلف عن القديم';
  static const eSessionEnded = 'انتهت الجلسة. سجّل دخول تاني';
}
