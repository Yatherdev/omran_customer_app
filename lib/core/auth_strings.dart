/// Every string on the five auth screens (omran-auth-prompt-v2, section 8).
/// TODO-COPY: all of these ship as written and await owner approval; the full
/// list lives in docs/MISSING_COPY.md. No Arabic literal belongs in a widget.
library;

abstract final class AuthStrings {
  // A1 login
  static const loginTitle = 'مرحبًا بعودتك!';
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


  // A2 signup
  static const signupTitle = 'أهلاً بيك في عمران';
  static const fieldName = 'الاسم';
  static const fieldNameHint = 'الاسم اللي تحب نناديك بيه';
  static const fieldPasswordHintSignup = 'باسورد من ٨ أحرف';
  static const passwordHintDots = '••••••••';
  static const confirmPasswordHint = 'أعد كتابة كلمة السر';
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
  static const eProviderOff =
      'تسجيل الدخول بجوجل مش متاح دلوقتي. استخدم بريدك وكلمة السر';

  // ===== v7 pack =====
  // headline block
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

  // v7 tagline (login + signup only)
  static const taglineLine1 = 'أثاث بيتعمل على مقاسك';
  static const taglineLine2 = 'وصنعة تفضل معاك سنين';

  // forgot tagline (under the lockup on A3)
  static const forgotTagline1 = 'استرجاع آمن وسريع';
  static const forgotTagline2 = 'كود التغيير بيوصلك على إيميلك';

  // v7 field labels / buttons / footers referenced by the v7 build tree
  static const emailLabel = 'الإيميل';
  static const passwordLabel = 'كلمة السر';
  static const forgotPasswordLink = 'نسيت كلمة السر؟';
  static const loginButton = 'دخول';
  static const noAccountLine = 'ليس لديك حساب؟';
  static const signupLink = 'إنشاء حساب';
  static const nameLabel = 'الاسم';
  static const signupButton = 'إنشاء حساب';
  static const signupTermsNote =
      'بإنشاء الحساب أنت موافق على شروط الاستخدام و سياسة الخصوصية';
  static const haveAccountLine = 'لديك حساب بالفعل؟';
  static const loginLink = 'تسجيل الدخول';
  static const sendCodeButton = 'ابعت رابط الاستعادة';
  static const rememberedItLine = 'هل تذكرتها؟';
  static const resendWaiting = 'مبعتناش الكود؟ ابعت تاني بعد';
  static const resendNow = 'ابعت تاني';
  static const confirmButton = 'تأكيد';
  static const changeEmail = 'تغيير الإيميل';
  static const newPasswordLabel = 'كلمة السر الجديدة';
  static const confirmPasswordLabel = 'تأكيد كلمة السر';
  static const passwordRule = 'لازم 8 حروف على الأقل، وفيها رقم أو رمز';
  static const savePasswordButton = 'احفظ كلمة السر';
  static const resetAfterSaveNote = 'هترجع تسجل دخول بعد الحفظ';
  // v7 success screen (delta pack)
  static const successHeadline1 = 'حسابك اتعمل';
  static const successHeadline2 = 'أهلاً بيك في عمران';
  static const successSubtitle = 'تقدر تتابع طلباتك وتفاصيل شغلك من هنا';
  static const successEmailLabel = 'الإيميل';
  static const successStateLabel = 'حالة الحساب';
  static const successStateValue = 'مفعّل';
  static const openAppButton = 'افتح التطبيق';

}
