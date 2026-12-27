import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In ar, this message translates to:
  /// **'الإنجليزية'**
  String get english;

  /// No description provided for @appLanguage.
  ///
  /// In ar, this message translates to:
  /// **'لغة التطبيق'**
  String get appLanguage;

  /// No description provided for @languageChangeRestartSafe.
  ///
  /// In ar, this message translates to:
  /// **'التغيير لحظي وآمن لكل شاشات التطبيق.'**
  String get languageChangeRestartSafe;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب تاني'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @next.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get next;

  /// No description provided for @done.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get done;

  /// No description provided for @continueText.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get continueText;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل...'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة. جرّب تاني.'**
  String get errorGeneric;

  /// No description provided for @offline.
  ///
  /// In ar, this message translates to:
  /// **'مش متصل بالإنترنت'**
  String get offline;

  /// No description provided for @noConnection.
  ///
  /// In ar, this message translates to:
  /// **'مفيش اتصال بالإنترنت'**
  String get noConnection;

  /// No description provided for @openSettings.
  ///
  /// In ar, this message translates to:
  /// **'افتح الإعدادات'**
  String get openSettings;

  /// No description provided for @requiredField.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get requiredField;

  /// No description provided for @optional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get optional;

  /// No description provided for @account.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get account;

  /// No description provided for @personalData.
  ///
  /// In ar, this message translates to:
  /// **'بياناتي'**
  String get personalData;

  /// No description provided for @accountPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get accountPassword;

  /// No description provided for @finances.
  ///
  /// In ar, this message translates to:
  /// **'حسابي المالي'**
  String get finances;

  /// No description provided for @warranties.
  ///
  /// In ar, this message translates to:
  /// **'ضماناتي'**
  String get warranties;

  /// No description provided for @support.
  ///
  /// In ar, this message translates to:
  /// **'الدعم'**
  String get support;

  /// No description provided for @whatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsapp;

  /// No description provided for @callUs.
  ///
  /// In ar, this message translates to:
  /// **'اتصل بينا'**
  String get callUs;

  /// No description provided for @callSecondNumber.
  ///
  /// In ar, this message translates to:
  /// **'اتصل بينا — الرقم التاني'**
  String get callSecondNumber;

  /// No description provided for @complaint.
  ///
  /// In ar, this message translates to:
  /// **'شكوى'**
  String get complaint;

  /// No description provided for @aboutApp.
  ///
  /// In ar, this message translates to:
  /// **'عن التطبيق'**
  String get aboutApp;

  /// No description provided for @aboutOmran.
  ///
  /// In ar, this message translates to:
  /// **'عن عمران'**
  String get aboutOmran;

  /// No description provided for @replacementPolicy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الاستبدال'**
  String get replacementPolicy;

  /// No description provided for @termsAndConditions.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والأحكام'**
  String get termsAndConditions;

  /// No description provided for @privacyPolicy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get privacyPolicy;

  /// No description provided for @logout.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logout;

  /// No description provided for @deleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get deleteAccount;

  /// No description provided for @myContent.
  ///
  /// In ar, this message translates to:
  /// **'محتواي'**
  String get myContent;

  /// No description provided for @loadAccountError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل حسابك'**
  String get loadAccountError;

  /// No description provided for @noAccount.
  ///
  /// In ar, this message translates to:
  /// **'مفيش حساب'**
  String get noAccount;

  /// No description provided for @loginWelcome.
  ///
  /// In ar, this message translates to:
  /// **'مرحبًا بعودتك'**
  String get loginWelcome;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'ادخل عشان تتابع طلباتك وتفاصيل شغلك'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In ar, this message translates to:
  /// **'إيميلك'**
  String get emailHint;

  /// No description provided for @forgotPassword.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة السر؟'**
  String get forgotPassword;

  /// No description provided for @login.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get login;

  /// No description provided for @noAccountQuestion.
  ///
  /// In ar, this message translates to:
  /// **'معندكش حساب؟'**
  String get noAccountQuestion;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'اعمل حساب'**
  String get createAccount;

  /// No description provided for @name.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get name;

  /// No description provided for @authPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر'**
  String get authPassword;

  /// No description provided for @passwordHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة السر'**
  String get passwordHint;

  /// No description provided for @passwordRule.
  ///
  /// In ar, this message translates to:
  /// **'٨ أحرف على الأقل'**
  String get passwordRule;

  /// No description provided for @signupWelcome.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بيك في عمران'**
  String get signupWelcome;

  /// No description provided for @signupSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'الاسم والإيميل وكلمة السر، وخلاص'**
  String get signupSubtitle;

  /// No description provided for @confirmPassword.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة السر'**
  String get confirmPassword;

  /// No description provided for @termsPrefix.
  ///
  /// In ar, this message translates to:
  /// **'بإنشاء الحساب أنت موافق على'**
  String get termsPrefix;

  /// No description provided for @terms.
  ///
  /// In ar, this message translates to:
  /// **'شروط الاستخدام'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get privacy;

  /// No description provided for @completeData.
  ///
  /// In ar, this message translates to:
  /// **'كمّل بياناتك'**
  String get completeData;

  /// No description provided for @forgotSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الإيميل اللي سجّلت بيه وهنبعتلك رابط ترجع بيه لحسابك.'**
  String get forgotSubtitle;

  /// No description provided for @sendRecoveryLink.
  ///
  /// In ar, this message translates to:
  /// **'ابعت رابط الاستعادة'**
  String get sendRecoveryLink;

  /// No description provided for @linkSent.
  ///
  /// In ar, this message translates to:
  /// **'اتبعت'**
  String get linkSent;

  /// No description provided for @confirmEmail.
  ///
  /// In ar, this message translates to:
  /// **'أكّد إيميلك'**
  String get confirmEmail;

  /// No description provided for @enterSixDigitCode.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الكود المكوّن من ٦ أرقام'**
  String get enterSixDigitCode;

  /// No description provided for @resendCode.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الكود'**
  String get resendCode;

  /// No description provided for @changeEmail.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الإيميل'**
  String get changeEmail;

  /// No description provided for @newPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر الجديدة'**
  String get newPassword;

  /// No description provided for @savePassword.
  ///
  /// In ar, this message translates to:
  /// **'احفظ كلمة السر'**
  String get savePassword;

  /// No description provided for @passwordsDiffer.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا السر مش متطابقتين'**
  String get passwordsDiffer;

  /// No description provided for @fullName.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك كامل'**
  String get fullName;

  /// No description provided for @invalidEgyptianPhone.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم موبايل مصري صحيح (١١ رقم يبدأ بـ ٠١)'**
  String get invalidEgyptianPhone;

  /// No description provided for @invalidAddress.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوانك (المنطقة والشارع)'**
  String get invalidAddress;

  /// No description provided for @accountDetails.
  ///
  /// In ar, this message translates to:
  /// **'بياناتي'**
  String get accountDetails;

  /// No description provided for @accountName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get accountName;

  /// No description provided for @accountPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الموبايل'**
  String get accountPhone;

  /// No description provided for @accountArea.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة والشارع'**
  String get accountArea;

  /// No description provided for @accountEmail.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل'**
  String get accountEmail;

  /// No description provided for @accountBirthDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get accountBirthDate;

  /// No description provided for @saveChanges.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التغييرات'**
  String get saveChanges;

  /// No description provided for @profileNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك الكامل'**
  String get profileNameRequired;

  /// No description provided for @profilePhoneRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم موبايل مصري صحيح'**
  String get profilePhoneRequired;

  /// No description provided for @profileAreaRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوانك'**
  String get profileAreaRequired;

  /// No description provided for @profileEmailRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب إيميلًا صحيحًا'**
  String get profileEmailRequired;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة السر؟'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال رابط الاستعادة'**
  String get forgotPasswordSend;

  /// No description provided for @forgotPasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل البريد الإلكتروني المسجل'**
  String get forgotPasswordHint;

  /// No description provided for @confirmEmailTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد البريد الإلكتروني'**
  String get confirmEmailTitle;

  /// No description provided for @confirmEmailHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التأكيد المكوّن من ستة أرقام'**
  String get confirmEmailHint;

  /// No description provided for @changePassword.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة السر'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر الحالية'**
  String get currentPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة السر الجديدة'**
  String get confirmNewPassword;

  /// No description provided for @passwordChanged.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة السر'**
  String get passwordChanged;

  /// No description provided for @phone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الموبايل'**
  String get phone;

  /// No description provided for @area.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة'**
  String get area;

  /// No description provided for @birthDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الميلاد'**
  String get birthDate;

  /// No description provided for @selectBirthDate.
  ///
  /// In ar, this message translates to:
  /// **'اختار تاريخ الميلاد'**
  String get selectBirthDate;

  /// No description provided for @saved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ'**
  String get saved;

  /// No description provided for @nameHint.
  ///
  /// In ar, this message translates to:
  /// **'اسمك'**
  String get nameHint;

  /// No description provided for @areaHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: مدينة نصر، شارع عباس العقاد'**
  String get areaHint;

  /// No description provided for @home.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get home;

  /// No description provided for @myRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get myRequests;

  /// No description provided for @chats.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات'**
  String get chats;

  /// No description provided for @goodMorning.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير'**
  String get goodMorning;

  /// No description provided for @goodEvening.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير'**
  String get goodEvening;

  /// No description provided for @goodNight.
  ///
  /// In ar, this message translates to:
  /// **'مساء النور'**
  String get goodNight;

  /// No description provided for @welcome.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بيك'**
  String get welcome;

  /// No description provided for @less.
  ///
  /// In ar, this message translates to:
  /// **'أقل'**
  String get less;

  /// No description provided for @more.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get more;

  /// No description provided for @requestSectionsIntro.
  ///
  /// In ar, this message translates to:
  /// **'اختار الأوضة اللي عايز تعملها. بعدها بناخد صورها ونسأل أسئلتها ومقاساتها.'**
  String get requestSectionsIntro;

  /// No description provided for @continueToPhotos.
  ///
  /// In ar, this message translates to:
  /// **'كمّل لتصوير الأوض'**
  String get continueToPhotos;

  /// No description provided for @requestSectionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'أقسام الطلب'**
  String get requestSectionsTitle;

  /// No description provided for @reviewRequest.
  ///
  /// In ar, this message translates to:
  /// **'راجع طلبك'**
  String get reviewRequest;

  /// No description provided for @rooms.
  ///
  /// In ar, this message translates to:
  /// **'الأوض'**
  String get rooms;

  /// No description provided for @photos.
  ///
  /// In ar, this message translates to:
  /// **'الصور'**
  String get photos;

  /// No description provided for @budget.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية'**
  String get budget;

  /// No description provided for @notes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظاتك'**
  String get notes;

  /// No description provided for @sendToAddress.
  ///
  /// In ar, this message translates to:
  /// **'هيتبعت على:'**
  String get sendToAddress;

  /// No description provided for @change.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get change;

  /// No description provided for @sendRequest.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الطلب إلى عمران'**
  String get sendRequest;

  /// No description provided for @backToEdit.
  ///
  /// In ar, this message translates to:
  /// **'رجوع للتعديل'**
  String get backToEdit;

  /// No description provided for @requestSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلبك'**
  String get requestSent;

  /// No description provided for @readyForReview.
  ///
  /// In ar, this message translates to:
  /// **'طلبك جاهز للمراجعة'**
  String get readyForReview;

  /// No description provided for @orderNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الطلب'**
  String get orderNumber;

  /// No description provided for @orderNumberWillArrive.
  ///
  /// In ar, this message translates to:
  /// **'رقمك هيوصلك في رسالة'**
  String get orderNumberWillArrive;

  /// No description provided for @requestType.
  ///
  /// In ar, this message translates to:
  /// **'نوع الطلب'**
  String get requestType;

  /// No description provided for @time.
  ///
  /// In ar, this message translates to:
  /// **'الوقت'**
  String get time;

  /// No description provided for @whatsNext.
  ///
  /// In ar, this message translates to:
  /// **'اللي جاي'**
  String get whatsNext;

  /// No description provided for @technicalReview.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة فنية للتصميم والمقاسات'**
  String get technicalReview;

  /// No description provided for @priceOffer.
  ///
  /// In ar, this message translates to:
  /// **'عرض السعر'**
  String get priceOffer;

  /// No description provided for @shareRequestPdf.
  ///
  /// In ar, this message translates to:
  /// **'شارك طلبك PDF'**
  String get shareRequestPdf;

  /// No description provided for @trackRequest.
  ///
  /// In ar, this message translates to:
  /// **'تابع طلبك'**
  String get trackRequest;

  /// No description provided for @requestReceived.
  ///
  /// In ar, this message translates to:
  /// **'استلمنا طلبك'**
  String get requestReceived;

  /// No description provided for @requestReviewDetails.
  ///
  /// In ar, this message translates to:
  /// **'هنراجع التصميم والمقاسات والخامات، ونتواصل معاك لو محتاجين أي تفاصيل قبل عرض السعر.'**
  String get requestReviewDetails;

  /// No description provided for @quote.
  ///
  /// In ar, this message translates to:
  /// **'عرض السعر'**
  String get quote;

  /// No description provided for @closeQuote.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get closeQuote;

  /// No description provided for @approvedQuote.
  ///
  /// In ar, this message translates to:
  /// **'العرض ده معتمد.'**
  String get approvedQuote;

  /// No description provided for @cancelledQuote.
  ///
  /// In ar, this message translates to:
  /// **'العرض ده ملغي.'**
  String get cancelledQuote;

  /// No description provided for @expiredQuote.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية العرض.'**
  String get expiredQuote;

  /// No description provided for @requestEdit.
  ///
  /// In ar, this message translates to:
  /// **'طلب تعديل'**
  String get requestEdit;

  /// No description provided for @approveQuote.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد العرض'**
  String get approveQuote;

  /// No description provided for @downloadPdf.
  ///
  /// In ar, this message translates to:
  /// **'نزّل PDF'**
  String get downloadPdf;

  /// No description provided for @financialStatus.
  ///
  /// In ar, this message translates to:
  /// **'الحالة المالية والدفعات'**
  String get financialStatus;

  /// No description provided for @loadPaymentsError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الدفعات'**
  String get loadPaymentsError;

  /// No description provided for @contract.
  ///
  /// In ar, this message translates to:
  /// **'العرض والعقد'**
  String get contract;

  /// No description provided for @signContract.
  ///
  /// In ar, this message translates to:
  /// **'توقيع العقد'**
  String get signContract;

  /// No description provided for @contractPreparing.
  ///
  /// In ar, this message translates to:
  /// **'العقد لسه بيتجهّز'**
  String get contractPreparing;

  /// No description provided for @contractPreparingDetails.
  ///
  /// In ar, this message translates to:
  /// **'أول ما الورشة تجهّز العقد هيوصلك من هنا وتقدر توقّعه.'**
  String get contractPreparingDetails;

  /// No description provided for @productionTracking.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الإنتاج'**
  String get productionTracking;

  /// No description provided for @delivery.
  ///
  /// In ar, this message translates to:
  /// **'التسليم والضمان'**
  String get delivery;

  /// No description provided for @chat.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات'**
  String get chat;

  /// No description provided for @notifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notifications;

  /// No description provided for @markAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get markAllRead;

  /// No description provided for @loadNotificationsError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الإشعارات'**
  String get loadNotificationsError;

  /// No description provided for @noNotifications.
  ///
  /// In ar, this message translates to:
  /// **'مفيش إشعارات'**
  String get noNotifications;

  /// No description provided for @noNotificationsMessage.
  ///
  /// In ar, this message translates to:
  /// **'أول ما يحصل جديد على طلبك هتلاقيه هنا'**
  String get noNotificationsMessage;

  /// No description provided for @conversations.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات'**
  String get conversations;

  /// No description provided for @conversationsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'كل طلب له محادثة لوحده'**
  String get conversationsSubtitle;

  /// No description provided for @conversationLoadError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل طلباتك'**
  String get conversationLoadError;

  /// No description provided for @conversationQuestion.
  ///
  /// In ar, this message translates to:
  /// **'استفسارك بخصوص إيه؟'**
  String get conversationQuestion;

  /// No description provided for @conversationChooseRequest.
  ///
  /// In ar, this message translates to:
  /// **'اختار الطلب اللي عايز تتكلم عنه، وهتفتح محادثة مع الخبير المسؤول عنه.'**
  String get conversationChooseRequest;

  /// No description provided for @noRequestsChats.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش طلبات. أول ما تبعت طلب، هتفتح محادثة مع الخبير المسؤول عنه.'**
  String get noRequestsChats;

  /// No description provided for @yourRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتك'**
  String get yourRequests;

  /// No description provided for @generalChat.
  ///
  /// In ar, this message translates to:
  /// **'محادثة عامة'**
  String get generalChat;

  /// No description provided for @messageHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالتك'**
  String get messageHint;

  /// No description provided for @send.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get send;

  /// No description provided for @loadMessagesError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الرسائل'**
  String get loadMessagesError;

  /// No description provided for @closedConversation.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة مقفولة. لو محتاج حاجة افتح طلب جديد أو كلمنا.'**
  String get closedConversation;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'النهارده'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In ar, this message translates to:
  /// **'إمبارح'**
  String get yesterday;

  /// No description provided for @now.
  ///
  /// In ar, this message translates to:
  /// **'دلوقتي'**
  String get now;

  /// No description provided for @thanksForRating.
  ///
  /// In ar, this message translates to:
  /// **'شكراً لتقييمك'**
  String get thanksForRating;

  /// No description provided for @warrantiesTitle.
  ///
  /// In ar, this message translates to:
  /// **'ضماناتي'**
  String get warrantiesTitle;

  /// No description provided for @warrantiesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الضمانات'**
  String get warrantiesLoadError;

  /// No description provided for @noWarranties.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ضمانات مسجلة'**
  String get noWarranties;

  /// No description provided for @noWarrantiesMessage.
  ///
  /// In ar, this message translates to:
  /// **'لما تستلم طلب، ضمان كل قسم بيتسجل هنا لوحده.'**
  String get noWarrantiesMessage;

  /// No description provided for @activeWarranties.
  ///
  /// In ar, this message translates to:
  /// **'سارية'**
  String get activeWarranties;

  /// No description provided for @daysRemaining.
  ///
  /// In ar, this message translates to:
  /// **'فاضل'**
  String get daysRemaining;

  /// No description provided for @complaintTitle.
  ///
  /// In ar, this message translates to:
  /// **'شكوى'**
  String get complaintTitle;

  /// No description provided for @sendComplaint.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الشكوى'**
  String get sendComplaint;

  /// No description provided for @problemType.
  ///
  /// In ar, this message translates to:
  /// **'نوع المشكلة'**
  String get problemType;

  /// No description provided for @chooseProblemType.
  ///
  /// In ar, this message translates to:
  /// **'اختار نوع المشكلة'**
  String get chooseProblemType;

  /// No description provided for @complaintSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال شكوتك'**
  String get complaintSent;

  /// No description provided for @complaintSentSoon.
  ///
  /// In ar, this message translates to:
  /// **'هنرجعلك في أقرب وقت.'**
  String get complaintSentSoon;

  /// No description provided for @complaintTicket.
  ///
  /// In ar, this message translates to:
  /// **'رقم بلاغك'**
  String get complaintTicket;

  /// No description provided for @complaintStaffReply.
  ///
  /// In ar, this message translates to:
  /// **'هيرد عليك موظف خلال ساعات العمل.'**
  String get complaintStaffReply;

  /// No description provided for @complaintPhotoError.
  ///
  /// In ar, this message translates to:
  /// **'الصورة ماترفعتش.'**
  String get complaintPhotoError;

  /// No description provided for @complaintDescription.
  ///
  /// In ar, this message translates to:
  /// **'وصف المشكلة'**
  String get complaintDescription;

  /// No description provided for @deliveryTitle.
  ///
  /// In ar, this message translates to:
  /// **'التسليم والضمان'**
  String get deliveryTitle;

  /// No description provided for @deliveryNotRecorded.
  ///
  /// In ar, this message translates to:
  /// **'التسليم لسه ما اتسجلش عندنا.'**
  String get deliveryNotRecorded;

  /// No description provided for @deliveryReview.
  ///
  /// In ar, this message translates to:
  /// **'قيّم التجربة'**
  String get deliveryReview;

  /// No description provided for @deliverySubmitReview.
  ///
  /// In ar, this message translates to:
  /// **'إرسال التقييم'**
  String get deliverySubmitReview;

  /// No description provided for @generalChatTitle.
  ///
  /// In ar, this message translates to:
  /// **'كلمنا من غير طلب'**
  String get generalChatTitle;

  /// No description provided for @generalChatSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سؤال عن الأسعار أو الخامات'**
  String get generalChatSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
