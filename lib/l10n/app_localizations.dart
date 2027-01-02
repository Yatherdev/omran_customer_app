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
  /// **'الحقل ده مطلوب'**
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
  /// **'مساء الخير'**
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
  /// **'تقدر تختار أكتر من أوضة.'**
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
  /// **'المراجعة الفنية'**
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
  /// **'وقّع العقد'**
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

  /// No description provided for @oneMinuteAgo.
  ///
  /// In ar, this message translates to:
  /// **'من دقيقة'**
  String get oneMinuteAgo;

  /// No description provided for @twoMinutesAgo.
  ///
  /// In ar, this message translates to:
  /// **'من دقيقتين'**
  String get twoMinutesAgo;

  /// No description provided for @minutesAgo.
  ///
  /// In ar, this message translates to:
  /// **'من {count} دقايق'**
  String minutesAgo(String count);

  /// No description provided for @notificationGenericTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على طلبك'**
  String get notificationGenericTitle;

  /// No description provided for @notificationChatReplyTitle.
  ///
  /// In ar, this message translates to:
  /// **'رد جديد من فريقنا'**
  String get notificationChatReplyTitle;

  /// No description provided for @notificationPaymentTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على دفعتك'**
  String get notificationPaymentTitle;

  /// No description provided for @notificationRefundTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم استرداد مبلغ'**
  String get notificationRefundTitle;

  /// No description provided for @notificationQuoteTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على عرض السعر'**
  String get notificationQuoteTitle;

  /// No description provided for @notificationFinalQuoteTitle.
  ///
  /// In ar, this message translates to:
  /// **'عرضك النهائي جاهز'**
  String get notificationFinalQuoteTitle;

  /// No description provided for @notificationInspectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على معاينة طلبك'**
  String get notificationInspectionTitle;

  /// No description provided for @notificationWarrantyTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الضمان'**
  String get notificationWarrantyTitle;

  /// No description provided for @notificationBookingTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على موعدك'**
  String get notificationBookingTitle;

  /// No description provided for @notificationExpertTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تعيين خبير لطلبك'**
  String get notificationExpertTitle;

  /// No description provided for @notificationComplaintTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على شكواك'**
  String get notificationComplaintTitle;

  /// No description provided for @notificationRequestTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث على طلبك'**
  String get notificationRequestTitle;

  /// No description provided for @notificationDeliveryTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل تسليم طلبك'**
  String get notificationDeliveryTitle;

  /// No description provided for @notificationContractTitle.
  ///
  /// In ar, this message translates to:
  /// **'العقد جاهز'**
  String get notificationContractTitle;

  /// No description provided for @placePhotoTitle.
  ///
  /// In ar, this message translates to:
  /// **'صورة المكان'**
  String get placePhotoTitle;

  /// No description provided for @placePhotoMessage.
  ///
  /// In ar, this message translates to:
  /// **'صورة واحدة للمكان كفاية. الخبير بيعرف المساحة الحقيقية من غير ما يسافر.'**
  String get placePhotoMessage;

  /// No description provided for @takePlacePhoto.
  ///
  /// In ar, this message translates to:
  /// **'صوّر المكان'**
  String get takePlacePhoto;

  /// No description provided for @placePhotoSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم — الصورة محفوظة'**
  String get placePhotoSaved;

  /// No description provided for @placePhotoFormats.
  ///
  /// In ar, this message translates to:
  /// **'JPG أو PNG · صورة واحدة'**
  String get placePhotoFormats;

  /// No description provided for @chooseFromGallery.
  ///
  /// In ar, this message translates to:
  /// **'اختار من المعرض'**
  String get chooseFromGallery;

  /// No description provided for @placeReadyQuestion.
  ///
  /// In ar, this message translates to:
  /// **'المكان جاهز إمتى؟'**
  String get placeReadyQuestion;

  /// No description provided for @placeReady.
  ///
  /// In ar, this message translates to:
  /// **'المكان جاهز للقياس (متشطب)'**
  String get placeReady;

  /// No description provided for @placeFinishing.
  ///
  /// In ar, this message translates to:
  /// **'لسه بيتشطب'**
  String get placeFinishing;

  /// No description provided for @placeUnderConstruction.
  ///
  /// In ar, this message translates to:
  /// **'تحت الإنشاء'**
  String get placeUnderConstruction;

  /// No description provided for @placeDesignOnly.
  ///
  /// In ar, this message translates to:
  /// **'تصميم بس'**
  String get placeDesignOnly;

  /// No description provided for @placePhotoOptional.
  ///
  /// In ar, this message translates to:
  /// **'صورة المكان اختيارية.'**
  String get placePhotoOptional;

  /// No description provided for @continueToQuestions.
  ///
  /// In ar, this message translates to:
  /// **'كمّل للأسئلة'**
  String get continueToQuestions;

  /// No description provided for @requestDraftMissing.
  ///
  /// In ar, this message translates to:
  /// **'الطلب مش موجود، ابدأ من اختيار الأوضة'**
  String get requestDraftMissing;

  /// No description provided for @roomNotFoundRestart.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة مش موجودة، ابدأ من اختيار الأوضة'**
  String get roomNotFoundRestart;

  /// No description provided for @savePlacePhotoError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ الصورة، جرّب تاني.'**
  String get savePlacePhotoError;

  /// No description provided for @requestReadError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نقرأ الطلب، جرّب تاني.'**
  String get requestReadError;

  /// No description provided for @roomNotFoundInRequest.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة مش موجودة في الطلب'**
  String get roomNotFoundInRequest;

  /// No description provided for @measurementValueInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الرقم مش منطقي، راجع المقاس (من ١٠ لـ٢٠٠٠ سم، أو سيبه فاضي).'**
  String get measurementValueInvalid;

  /// No description provided for @roomKitchen.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ'**
  String get roomKitchen;

  /// No description provided for @roomBedroom.
  ///
  /// In ar, this message translates to:
  /// **'أوضة نوم'**
  String get roomBedroom;

  /// No description provided for @roomDressing.
  ///
  /// In ar, this message translates to:
  /// **'دريسنج'**
  String get roomDressing;

  /// No description provided for @roomKids.
  ///
  /// In ar, this message translates to:
  /// **'غرفة أطفال'**
  String get roomKids;

  /// No description provided for @roomSofa.
  ///
  /// In ar, this message translates to:
  /// **'ركنة أو أنتريه'**
  String get roomSofa;

  /// No description provided for @roomDining.
  ///
  /// In ar, this message translates to:
  /// **'سفرة'**
  String get roomDining;

  /// No description provided for @roomTv.
  ///
  /// In ar, this message translates to:
  /// **'وحدة تليفزيون'**
  String get roomTv;

  /// No description provided for @roomOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get roomOther;

  /// No description provided for @roomGeneric.
  ///
  /// In ar, this message translates to:
  /// **'أوضة'**
  String get roomGeneric;

  /// No description provided for @roomMeasurementsTitle.
  ///
  /// In ar, this message translates to:
  /// **'مقاسات {roomName}'**
  String roomMeasurementsTitle(String roomName);

  /// No description provided for @roomMeasurementsMessage.
  ///
  /// In ar, this message translates to:
  /// **'الحقول اللي بتخص الأوضة دي بس، وكل رقم بيقول جاي منين: مقيس ولا تقديري.'**
  String get roomMeasurementsMessage;

  /// No description provided for @haveMeasurements.
  ///
  /// In ar, this message translates to:
  /// **'عندي المقاسات'**
  String get haveMeasurements;

  /// No description provided for @estimatedMeasurements.
  ///
  /// In ar, this message translates to:
  /// **'تقديري'**
  String get estimatedMeasurements;

  /// No description provided for @omranMeasures.
  ///
  /// In ar, this message translates to:
  /// **'عمران يقيس'**
  String get omranMeasures;

  /// No description provided for @continueToRoomNotes.
  ///
  /// In ar, this message translates to:
  /// **'كمّل لملاحظات {roomName}'**
  String continueToRoomNotes(String roomName);

  /// No description provided for @measurementMeasured.
  ///
  /// In ar, this message translates to:
  /// **'مقيس'**
  String get measurementMeasured;

  /// No description provided for @measurementUnknown.
  ///
  /// In ar, this message translates to:
  /// **'مش معروف'**
  String get measurementUnknown;

  /// No description provided for @measurementGeneric.
  ///
  /// In ar, this message translates to:
  /// **'المقاس'**
  String get measurementGeneric;

  /// No description provided for @measurementCentimeters.
  ///
  /// In ar, this message translates to:
  /// **'سم'**
  String get measurementCentimeters;

  /// No description provided for @measurementRoomLength.
  ///
  /// In ar, this message translates to:
  /// **'طول الغرفة'**
  String get measurementRoomLength;

  /// No description provided for @measurementRoomWidth.
  ///
  /// In ar, this message translates to:
  /// **'عرض الغرفة'**
  String get measurementRoomWidth;

  /// No description provided for @measurementWallLength.
  ///
  /// In ar, this message translates to:
  /// **'طول الحائط'**
  String get measurementWallLength;

  /// No description provided for @measurementDepth.
  ///
  /// In ar, this message translates to:
  /// **'العمق'**
  String get measurementDepth;

  /// No description provided for @measurementCeilingHeight.
  ///
  /// In ar, this message translates to:
  /// **'ارتفاع السقف'**
  String get measurementCeilingHeight;

  /// No description provided for @measurementMattressSize.
  ///
  /// In ar, this message translates to:
  /// **'مقاس المرتبة'**
  String get measurementMattressSize;

  /// No description provided for @measurementWallWidth.
  ///
  /// In ar, this message translates to:
  /// **'عرض الحائط'**
  String get measurementWallWidth;

  /// No description provided for @measurementWardrobeLength.
  ///
  /// In ar, this message translates to:
  /// **'طول الدولاب'**
  String get measurementWardrobeLength;

  /// No description provided for @measurementWardrobeDepth.
  ///
  /// In ar, this message translates to:
  /// **'عمق الدولاب'**
  String get measurementWardrobeDepth;

  /// No description provided for @measurementStorageDepth.
  ///
  /// In ar, this message translates to:
  /// **'عمق التخزين'**
  String get measurementStorageDepth;

  /// No description provided for @measurementBedSize.
  ///
  /// In ar, this message translates to:
  /// **'مقاس السرير'**
  String get measurementBedSize;

  /// No description provided for @measurementWallArea.
  ///
  /// In ar, this message translates to:
  /// **'مساحة الحوائط'**
  String get measurementWallArea;

  /// No description provided for @measurementRequiredSpace.
  ///
  /// In ar, this message translates to:
  /// **'المساحة اللازمة'**
  String get measurementRequiredSpace;

  /// No description provided for @measurementTableLength.
  ///
  /// In ar, this message translates to:
  /// **'طول الطربيزة'**
  String get measurementTableLength;

  /// No description provided for @measurementTableWidth.
  ///
  /// In ar, this message translates to:
  /// **'عرض الطربيزة'**
  String get measurementTableWidth;

  /// No description provided for @measurementClearance.
  ///
  /// In ar, this message translates to:
  /// **'مساحة الحركة'**
  String get measurementClearance;

  /// No description provided for @measurementTvUnitWidth.
  ///
  /// In ar, this message translates to:
  /// **'عرض وحدة التليفزيون'**
  String get measurementTvUnitWidth;

  /// No description provided for @measurementHeight.
  ///
  /// In ar, this message translates to:
  /// **'الارتفاع'**
  String get measurementHeight;

  /// No description provided for @measurementWalls.
  ///
  /// In ar, this message translates to:
  /// **'الحوائط'**
  String get measurementWalls;

  /// No description provided for @measurementCountertop.
  ///
  /// In ar, this message translates to:
  /// **'الرخام'**
  String get measurementCountertop;

  /// No description provided for @measurementRoomLengthHint.
  ///
  /// In ar, this message translates to:
  /// **'من الجدار للجدار'**
  String get measurementRoomLengthHint;

  /// No description provided for @measurementRoomWidthHint.
  ///
  /// In ar, this message translates to:
  /// **'العرض اللي السرير هيتحط فيه'**
  String get measurementRoomWidthHint;

  /// No description provided for @measurementWallLengthHint.
  ///
  /// In ar, this message translates to:
  /// **'أطول حائط في الأوضة'**
  String get measurementWallLengthHint;

  /// No description provided for @measurementDepthHint.
  ///
  /// In ar, this message translates to:
  /// **'من الحائط لأول حاجة قدامه'**
  String get measurementDepthHint;

  /// No description provided for @measurementCeilingHint.
  ///
  /// In ar, this message translates to:
  /// **'بعد التشطيب'**
  String get measurementCeilingHint;

  /// No description provided for @roomNotesTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظاتك على {roomName}'**
  String roomNotesTitle(String roomName);

  /// No description provided for @roomNotesMessage.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اللي يهمك في الأوضة دي. لو عندك ملاحظة على صورة معينة، اكتب رقمها زي ما هو فوق.'**
  String get roomNotesMessage;

  /// No description provided for @yourPhotos.
  ///
  /// In ar, this message translates to:
  /// **'صورك'**
  String get yourPhotos;

  /// No description provided for @yourNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظاتك'**
  String get yourNotes;

  /// No description provided for @roomNotesHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: صورة رقم ٢ هي الجدار اللي هيتحط عليه الدولاب'**
  String get roomNotesHint;

  /// No description provided for @roomNoteOptional.
  ///
  /// In ar, this message translates to:
  /// **'الملاحظة اختيارية. تقدر تكمّل من غيرها.'**
  String get roomNoteOptional;

  /// No description provided for @continueToBudget.
  ///
  /// In ar, this message translates to:
  /// **'كمّل · الأولويات والميزانية'**
  String get continueToBudget;

  /// No description provided for @remaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get remaining;

  /// No description provided for @paid.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع'**
  String get paid;

  /// No description provided for @orderTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الطلب'**
  String get orderTotal;

  /// No description provided for @due.
  ///
  /// In ar, this message translates to:
  /// **'مستحق'**
  String get due;

  /// No description provided for @payments.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات'**
  String get payments;

  /// No description provided for @paymentSchedule.
  ///
  /// In ar, this message translates to:
  /// **'جدول دفعاتك'**
  String get paymentSchedule;

  /// No description provided for @pay.
  ///
  /// In ar, this message translates to:
  /// **'ادفع'**
  String get pay;

  /// No description provided for @uploadPaymentProof.
  ///
  /// In ar, this message translates to:
  /// **'ارفع إثبات الدفع'**
  String get uploadPaymentProof;

  /// No description provided for @warranty.
  ///
  /// In ar, this message translates to:
  /// **'الضمان'**
  String get warranty;

  /// No description provided for @warrantyTerms.
  ///
  /// In ar, this message translates to:
  /// **'شروط الضمان'**
  String get warrantyTerms;

  /// No description provided for @receipts.
  ///
  /// In ar, this message translates to:
  /// **'الإيصالات'**
  String get receipts;

  /// No description provided for @downloadReceipts.
  ///
  /// In ar, this message translates to:
  /// **'حمّل إيصالاتك'**
  String get downloadReceipts;

  /// No description provided for @seeAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get seeAll;

  /// No description provided for @recentPayments.
  ///
  /// In ar, this message translates to:
  /// **'آخر المدفوعات'**
  String get recentPayments;

  /// No description provided for @draft.
  ///
  /// In ar, this message translates to:
  /// **'مسودة'**
  String get draft;

  /// No description provided for @receivedUnderReview.
  ///
  /// In ar, this message translates to:
  /// **'وصلتنا، بنراجع'**
  String get receivedUnderReview;

  /// No description provided for @review.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get review;

  /// No description provided for @waitingReply.
  ///
  /// In ar, this message translates to:
  /// **'مستني ردك'**
  String get waitingReply;

  /// No description provided for @quoteReady.
  ///
  /// In ar, this message translates to:
  /// **'فيه عرض سعر'**
  String get quoteReady;

  /// No description provided for @negotiating.
  ///
  /// In ar, this message translates to:
  /// **'تفاوض'**
  String get negotiating;

  /// No description provided for @beingVerified.
  ///
  /// In ar, this message translates to:
  /// **'قيد التحقق'**
  String get beingVerified;

  /// No description provided for @awaitingContract.
  ///
  /// In ar, this message translates to:
  /// **'مستني التعاقد'**
  String get awaitingContract;

  /// No description provided for @contracted.
  ///
  /// In ar, this message translates to:
  /// **'متعاقد'**
  String get contracted;

  /// No description provided for @production.
  ///
  /// In ar, this message translates to:
  /// **'في التصنيع'**
  String get production;

  /// No description provided for @readyDelivery.
  ///
  /// In ar, this message translates to:
  /// **'جاهز للتسليم'**
  String get readyDelivery;

  /// No description provided for @delivered.
  ///
  /// In ar, this message translates to:
  /// **'اتسلم'**
  String get delivered;

  /// No description provided for @closed.
  ///
  /// In ar, this message translates to:
  /// **'مقفل'**
  String get closed;

  /// No description provided for @cancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get cancelled;

  /// No description provided for @needsChanges.
  ///
  /// In ar, this message translates to:
  /// **'محتاج تعديل'**
  String get needsChanges;

  /// No description provided for @noRequestsYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه ما عندكش طلبات'**
  String get noRequestsYet;

  /// No description provided for @startFirstRequestIt.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ أول طلب وهيظهر هنا'**
  String get startFirstRequestIt;

  /// No description provided for @request.
  ///
  /// In ar, this message translates to:
  /// **'طلب'**
  String get request;

  /// No description provided for @weCouldnTLoad.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل طلبك، جرّب تاني.'**
  String get weCouldnTLoad;

  /// No description provided for @sent.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال'**
  String get sent;

  /// No description provided for @underTechnicalReview.
  ///
  /// In ar, this message translates to:
  /// **'جاري المراجعة الفنية'**
  String get underTechnicalReview;

  /// No description provided for @weNeedSmallClarification.
  ///
  /// In ar, this message translates to:
  /// **'نحتاج توضيح بسيط'**
  String get weNeedSmallClarification;

  /// No description provided for @quoteIsReady.
  ///
  /// In ar, this message translates to:
  /// **'عرض السعر جاهز'**
  String get quoteIsReady;

  /// No description provided for @underNegotiation.
  ///
  /// In ar, this message translates to:
  /// **'تحت التفاوض'**
  String get underNegotiation;

  /// No description provided for @contracted2.
  ///
  /// In ar, this message translates to:
  /// **'اتعاقدنا'**
  String get contracted2;

  /// No description provided for @delivered2.
  ///
  /// In ar, this message translates to:
  /// **'اتسلّم'**
  String get delivered2;

  /// No description provided for @closed2.
  ///
  /// In ar, this message translates to:
  /// **'مقفول'**
  String get closed2;

  /// No description provided for @progress.
  ///
  /// In ar, this message translates to:
  /// **'قيد المتابعة'**
  String get progress;

  /// No description provided for @discardThisDraft.
  ///
  /// In ar, this message translates to:
  /// **'تلغي المسودة؟'**
  String get discardThisDraft;

  /// No description provided for @cancelThisRequest.
  ///
  /// In ar, this message translates to:
  /// **'تلغي الطلب؟'**
  String get cancelThisRequest;

  /// No description provided for @draftWillBeRemoved.
  ///
  /// In ar, this message translates to:
  /// **'المسودة هتتشال من «المسودات» ومش هتكمل. الصور اللي رفعتها هتفضل عندنا.'**
  String get draftWillBeRemoved;

  /// No description provided for @requestWillBeCancelled.
  ///
  /// In ar, this message translates to:
  /// **'الطلب هيتلغي ومش هنكمل عليه. تقدر تبدأ طلب جديد في أي وقت.'**
  String get requestWillBeCancelled;

  /// No description provided for @discardDraft.
  ///
  /// In ar, this message translates to:
  /// **'الغي المسودة'**
  String get discardDraft;

  /// No description provided for @cancelRequest.
  ///
  /// In ar, this message translates to:
  /// **'الغي الطلب'**
  String get cancelRequest;

  /// No description provided for @draftDiscarded.
  ///
  /// In ar, this message translates to:
  /// **'المسودة اتلغت'**
  String get draftDiscarded;

  /// No description provided for @requestCancelled.
  ///
  /// In ar, this message translates to:
  /// **'الطلب اتلغى'**
  String get requestCancelled;

  /// No description provided for @followRequest.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الطلب'**
  String get followRequest;

  /// No description provided for @offlineShowingLastSaved.
  ///
  /// In ar, this message translates to:
  /// **'مش متصل — ببنعرض آخر حاجة محفوظة'**
  String get offlineShowingLastSaved;

  /// No description provided for @weCouldnTLoad2.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل طلبك'**
  String get weCouldnTLoad2;

  /// No description provided for @noRequestHere.
  ///
  /// In ar, this message translates to:
  /// **'مفيش طلب هنا'**
  String get noRequestHere;

  /// No description provided for @thisRequestDoesnT.
  ///
  /// In ar, this message translates to:
  /// **'الطلب ده مش موجود أو مش بتاعك.'**
  String get thisRequestDoesnT;

  /// No description provided for @backMyRequests.
  ///
  /// In ar, this message translates to:
  /// **'رجوع لطلباتي'**
  String get backMyRequests;

  /// No description provided for @continueRequestWhereLeft.
  ///
  /// In ar, this message translates to:
  /// **'كمّل طلبك من حيث ما وقفت'**
  String get continueRequestWhereLeft;

  /// No description provided for @discardDraft2.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء المسودة'**
  String get discardDraft2;

  /// No description provided for @cancelRequest2.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الطلب'**
  String get cancelRequest2;

  /// No description provided for @requestPayments.
  ///
  /// In ar, this message translates to:
  /// **'دفعات الطلب'**
  String get requestPayments;

  /// No description provided for @tapToReply.
  ///
  /// In ar, this message translates to:
  /// **'اضغط للرد'**
  String get tapToReply;

  /// No description provided for @activeTab.
  ///
  /// In ar, this message translates to:
  /// **'الحالية'**
  String get activeTab;

  /// No description provided for @draftsTab.
  ///
  /// In ar, this message translates to:
  /// **'المسودات'**
  String get draftsTab;

  /// No description provided for @finishedTab.
  ///
  /// In ar, this message translates to:
  /// **'المنتهية'**
  String get finishedTab;

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'عمران'**
  String get appTitle;

  /// No description provided for @stepChooseType.
  ///
  /// In ar, this message translates to:
  /// **'اختيار النوع'**
  String get stepChooseType;

  /// No description provided for @stepRooms.
  ///
  /// In ar, this message translates to:
  /// **'أقسام الطلب'**
  String get stepRooms;

  /// No description provided for @stepPhotosAndPlace.
  ///
  /// In ar, this message translates to:
  /// **'الصور والمكان'**
  String get stepPhotosAndPlace;

  /// No description provided for @stepQuestionOptions.
  ///
  /// In ar, this message translates to:
  /// **'الأسئلة'**
  String get stepQuestionOptions;

  /// No description provided for @stepQuestionUsage.
  ///
  /// In ar, this message translates to:
  /// **'الاستخدام والأجهزة'**
  String get stepQuestionUsage;

  /// No description provided for @stepPhotos.
  ///
  /// In ar, this message translates to:
  /// **'الصور'**
  String get stepPhotos;

  /// No description provided for @stepPhotoNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات الصور'**
  String get stepPhotoNotes;

  /// No description provided for @stepPlace.
  ///
  /// In ar, this message translates to:
  /// **'المكان'**
  String get stepPlace;

  /// No description provided for @stepQuestions.
  ///
  /// In ar, this message translates to:
  /// **'الأسئلة'**
  String get stepQuestions;

  /// No description provided for @stepSizes.
  ///
  /// In ar, this message translates to:
  /// **'المقاسات'**
  String get stepSizes;

  /// No description provided for @stepNotes.
  ///
  /// In ar, this message translates to:
  /// **'الملاحظات'**
  String get stepNotes;

  /// No description provided for @stepPrioritiesBudget.
  ///
  /// In ar, this message translates to:
  /// **'الأولويات والميزانية'**
  String get stepPrioritiesBudget;

  /// No description provided for @stepReview.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة'**
  String get stepReview;

  /// No description provided for @stepOfTotal.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {step} من {total} · {name}'**
  String stepOfTotal(String step, String total, String name);

  /// No description provided for @tellUsWhatMatters.
  ///
  /// In ar, this message translates to:
  /// **'قولنا إيه الأهم بالنسبالك، والمبلغ اللي في دماغك. كله اختياري — اللي مش عارفه سيبه فاضي.'**
  String get tellUsWhatMatters;

  /// No description provided for @whatMattersMost.
  ///
  /// In ar, this message translates to:
  /// **'إيه الأهم بالنسبالك؟'**
  String get whatMattersMost;

  /// No description provided for @roughBudget.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية التقريبية'**
  String get roughBudget;

  /// No description provided for @orEnterExactAmount.
  ///
  /// In ar, this message translates to:
  /// **'أو اكتب مبلغك بالظبط'**
  String get orEnterExactAmount;

  /// No description provided for @from.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get from;

  /// No description provided for @text.
  ///
  /// In ar, this message translates to:
  /// **'إلى'**
  String get text;

  /// No description provided for @lowestAmount.
  ///
  /// In ar, this message translates to:
  /// **'أقل مبلغ'**
  String get lowestAmount;

  /// No description provided for @highestAmount.
  ///
  /// In ar, this message translates to:
  /// **'أعلى مبلغ'**
  String get highestAmount;

  /// No description provided for @leaveThemBlankIf.
  ///
  /// In ar, this message translates to:
  /// **'لو مش عارف، سيب خانتين المبلغ فاضيين — مش شرط.'**
  String get leaveThemBlankIf;

  /// No description provided for @continueReview.
  ///
  /// In ar, this message translates to:
  /// **'كمّل للمراجعة'**
  String get continueReview;

  /// No description provided for @style.
  ///
  /// In ar, this message translates to:
  /// **'الطراز'**
  String get style;

  /// No description provided for @materialLevel.
  ///
  /// In ar, this message translates to:
  /// **'فئة الخامة'**
  String get materialLevel;

  /// No description provided for @whatMatters.
  ///
  /// In ar, this message translates to:
  /// **'إيه المهم بالنسبالك'**
  String get whatMatters;

  /// No description provided for @howDoDoorsOpen.
  ///
  /// In ar, this message translates to:
  /// **'الأبواب بتفتح إزاي؟'**
  String get howDoDoorsOpen;

  /// No description provided for @kitchenStorage.
  ///
  /// In ar, this message translates to:
  /// **'التخزين في المطبخ'**
  String get kitchenStorage;

  /// No description provided for @appliances.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة الكهربائية'**
  String get appliances;

  /// No description provided for @numberChairs.
  ///
  /// In ar, this message translates to:
  /// **'عدد الكراسي'**
  String get numberChairs;

  /// No description provided for @weCouldnTRead.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نقرأ الطلب، جرّب تاني.'**
  String get weCouldnTRead;

  /// No description provided for @weCouldnTRead2.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نقرأ الأوضة'**
  String get weCouldnTRead2;

  /// No description provided for @quickChoicesEveryAnswer.
  ///
  /// In ar, this message translates to:
  /// **'اختيارات سريعة. كل إجابة بتساعد الخبير يفهم الأوضة من غير مكالمة.'**
  String get quickChoicesEveryAnswer;

  /// No description provided for @questionStyle.
  ///
  /// In ar, this message translates to:
  /// **'الطراز'**
  String get questionStyle;

  /// No description provided for @questionLevel.
  ///
  /// In ar, this message translates to:
  /// **'فئة الخامة'**
  String get questionLevel;

  /// No description provided for @questionNeeds.
  ///
  /// In ar, this message translates to:
  /// **'إيه اللي محتاجه في المطبخ؟'**
  String get questionNeeds;

  /// No description provided for @questionDoors.
  ///
  /// In ar, this message translates to:
  /// **'الأبواب بتفتح إزاي؟'**
  String get questionDoors;

  /// No description provided for @questionAppliances.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة الكهربائية'**
  String get questionAppliances;

  /// No description provided for @questionChairs.
  ///
  /// In ar, this message translates to:
  /// **'عدد الكراسي'**
  String get questionChairs;

  /// No description provided for @questionsForRoom.
  ///
  /// In ar, this message translates to:
  /// **'أسئلة {room}'**
  String questionsForRoom(Object room);

  /// No description provided for @continueToRoomSizes.
  ///
  /// In ar, this message translates to:
  /// **'كمّل لمقاسات {room}'**
  String continueToRoomSizes(Object room);

  /// No description provided for @theRoom.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة'**
  String get theRoom;

  /// No description provided for @weCouldnTLoad3.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الملخص'**
  String get weCouldnTLoad3;

  /// No description provided for @weCouldnTSave.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ آخر تعديلاتك. جرّب تاني.'**
  String get weCouldnTSave;

  /// No description provided for @thereSNoRoom.
  ///
  /// In ar, this message translates to:
  /// **'مفيش أوضة في الطلب لسه، ابدأ من اختيار الأوضة.'**
  String get thereSNoRoom;

  /// No description provided for @anyNotesRoom.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات أي أوضة؟'**
  String get anyNotesRoom;

  /// No description provided for @noNotes.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ملاحظات'**
  String get noNotes;

  /// No description provided for @offlineSendingNeedsConnection.
  ///
  /// In ar, this message translates to:
  /// **'مش متصل — الإرسال محتاج نت'**
  String get offlineSendingNeedsConnection;

  /// No description provided for @noRequestYet.
  ///
  /// In ar, this message translates to:
  /// **'مفيش طلب لسه'**
  String get noRequestYet;

  /// No description provided for @startWithPhotoSummary.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بصورة، وبعدها الملخص بيتكوّن لوحده.'**
  String get startWithPhotoSummary;

  /// No description provided for @startWithPhotos.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من الصور'**
  String get startWithPhotos;

  /// No description provided for @everythingIsReady.
  ///
  /// In ar, this message translates to:
  /// **'كل حاجة جاهزة'**
  String get everythingIsReady;

  /// No description provided for @canStillSendIt.
  ///
  /// In ar, this message translates to:
  /// **'تقدر ترسل برضه'**
  String get canStillSendIt;

  /// No description provided for @thereSNoPrice.
  ///
  /// In ar, this message translates to:
  /// **'مفيش سعر هنا — العرض بييجي بعد المراجعة.'**
  String get thereSNoPrice;

  /// No description provided for @summaryReadyCount.
  ///
  /// In ar, this message translates to:
  /// **'{done} من {total} جاهزة'**
  String summaryReadyCount(Object done, Object total);

  /// No description provided for @summaryWillBeSentTo.
  ///
  /// In ar, this message translates to:
  /// **'هيتبعت على: {to}'**
  String summaryWillBeSentTo(Object to);

  /// No description provided for @yourRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلبك'**
  String get yourRequest;

  /// No description provided for @weCouldnTLoadPhotos.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل صورك، جرّب تاني.'**
  String get weCouldnTLoadPhotos;

  /// No description provided for @cameraPermissionNeeded.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق محتاج إذن الكاميرا والصور. افتح إعدادات الموبايل واسمح بيهم.'**
  String get cameraPermissionNeeded;

  /// No description provided for @weCouldnTOpenCamera.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح الكاميرا، جرّب تاني.'**
  String get weCouldnTOpenCamera;

  /// No description provided for @uploadAtLeastOnePhoto.
  ///
  /// In ar, this message translates to:
  /// **'ارفع صورة واحدة على الأقل من الأوضة'**
  String get uploadAtLeastOnePhoto;

  /// No description provided for @weCouldnTSavePhoto.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ الصورة، جرّب تاني.'**
  String get weCouldnTSavePhoto;

  /// No description provided for @deleteThisPhoto.
  ///
  /// In ar, this message translates to:
  /// **'تحذف الصورة؟'**
  String get deleteThisPhoto;

  /// No description provided for @photoWillBeRemoved.
  ///
  /// In ar, this message translates to:
  /// **'الصورة هتتشال من الطلب.'**
  String get photoWillBeRemoved;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'احذف'**
  String get delete;

  /// No description provided for @designPhotos.
  ///
  /// In ar, this message translates to:
  /// **'صور التصميم'**
  String get designPhotos;

  /// No description provided for @onePhotoIsEnough.
  ///
  /// In ar, this message translates to:
  /// **'صورة واحدة كفاية نبدأ بيها. ولو عاجبك التفصيل في صورة والمقاس في صورة تانية، ارفعهم كلهم.'**
  String get onePhotoIsEnough;

  /// No description provided for @uploadRoomPhotosFrom.
  ///
  /// In ar, this message translates to:
  /// **'ارفع صور الأوضة من جهازك'**
  String get uploadRoomPhotosFrom;

  /// No description provided for @jPGOrPNGUp.
  ///
  /// In ar, this message translates to:
  /// **'JPG أو PNG'**
  String get jPGOrPNGUp;

  /// No description provided for @photosStayPhoneWe.
  ///
  /// In ar, this message translates to:
  /// **'ارفع صور التصميم اللي عاجبك'**
  String get photosStayPhoneWe;

  /// No description provided for @weCouldnTLoad4.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل رقم طلبك، جرّب تاني.'**
  String get weCouldnTLoad4;

  /// No description provided for @weCouldnTPrepare.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نجهّز الورقة، جرّب تاني.'**
  String get weCouldnTPrepare;

  /// No description provided for @within.
  ///
  /// In ar, this message translates to:
  /// **'خلال '**
  String get within;

  /// No description provided for @afterReviewWithIts.
  ///
  /// In ar, this message translates to:
  /// **'بعد المراجعة، ومكتوب فيه تاريخ انتهاء صلاحيته'**
  String get afterReviewWithIts;

  /// No description provided for @roomPhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة {room}'**
  String roomPhoto(Object room);

  /// No description provided for @continueToRoomPhotoNotes.
  ///
  /// In ar, this message translates to:
  /// **'كمّل لملاحظات الصور'**
  String get continueToRoomPhotoNotes;

  /// No description provided for @uploadingCount.
  ///
  /// In ar, this message translates to:
  /// **'بنرفع {done} من {total}'**
  String uploadingCount(Object done, Object total);

  /// No description provided for @withinText.
  ///
  /// In ar, this message translates to:
  /// **'خلال {duration}'**
  String withinText(Object duration);

  /// No description provided for @continueButton.
  ///
  /// In ar, this message translates to:
  /// **'كمّل'**
  String get continueButton;

  /// No description provided for @weCouldnTLoad5.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل ملاحظاتك، جرّب تاني.'**
  String get weCouldnTLoad5;

  /// No description provided for @noPhotosYet.
  ///
  /// In ar, this message translates to:
  /// **'مفيش صور لسه'**
  String get noPhotosYet;

  /// No description provided for @goBackPhotosUpload.
  ///
  /// In ar, this message translates to:
  /// **'ارجع للصور وارفع صورة واحدة على الأقل، وبعدها تكتب ملاحظتك عليها.'**
  String get goBackPhotosUpload;

  /// No description provided for @backPhotos.
  ///
  /// In ar, this message translates to:
  /// **'ارجع للصور'**
  String get backPhotos;

  /// No description provided for @weCouldnTShow.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نعرض صورك دلوقتي، جرّب تاني من فوق.'**
  String get weCouldnTShow;

  /// No description provided for @writeNotesEachPhoto.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ملاحظاتك على كل صورة'**
  String get writeNotesEachPhoto;

  /// No description provided for @photosAreNumberedEach.
  ///
  /// In ar, this message translates to:
  /// **'لو مفيش حاجة، سيبها فاضية.'**
  String get photosAreNumberedEach;

  /// No description provided for @noPinsOrMarking.
  ///
  /// In ar, this message translates to:
  /// **'مفيش دبابيس ولا تعليم على الصورة. رقم الصورة وملاحظتك، وخلاص — تقدر ترجع تعدّل في أي وقت قبل الإرسال.'**
  String get noPinsOrMarking;

  /// No description provided for @skipNotes.
  ///
  /// In ar, this message translates to:
  /// **'تخطّى الملاحظات'**
  String get skipNotes;

  /// No description provided for @weCouldnTSave2.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ دلوقتي، جرّب تاني.'**
  String get weCouldnTSave2;

  /// No description provided for @saving.
  ///
  /// In ar, this message translates to:
  /// **'بيتحفظ…'**
  String get saving;

  /// No description provided for @thisSectionIsnT.
  ///
  /// In ar, this message translates to:
  /// **'القسم مش موجود في الكتالوج.'**
  String get thisSectionIsnT;

  /// No description provided for @weCouldnTStart.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نبدأ الطلب، جرّب تاني.'**
  String get weCouldnTStart;

  /// No description provided for @chooseRoomFirst.
  ///
  /// In ar, this message translates to:
  /// **'اختار أوضة الأول'**
  String get chooseRoomFirst;

  /// No description provided for @weCouldnTSave3.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ الاختيار، جرّب تاني.'**
  String get weCouldnTSave3;

  /// No description provided for @thisRequestDoesnT2.
  ///
  /// In ar, this message translates to:
  /// **'الطلب مش موجود'**
  String get thisRequestDoesnT2;

  /// No description provided for @sectionNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'القسم «{name}» مش متاح دلوقتي، جرّب تاني بعد شوية.'**
  String sectionNotAvailable(Object name);

  /// No description provided for @weCouldnTResolveSection.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحدد قسم {section} دلوقتي، جرّب تاني.'**
  String weCouldnTResolveSection(Object section);

  /// No description provided for @roomStepOf.
  ///
  /// In ar, this message translates to:
  /// **'أوضة {number} من {total} · {step}'**
  String roomStepOf(Object number, Object step, Object total);

  /// No description provided for @offerAfterReview.
  ///
  /// In ar, this message translates to:
  /// **'بعد المراجعة، ومكتوب فيه تاريخ انتهاء صلاحيته'**
  String get offerAfterReview;

  /// No description provided for @photoNumber.
  ///
  /// In ar, this message translates to:
  /// **'صورة {number}'**
  String photoNumber(Object number);

  /// No description provided for @writeYourNote.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ملاحظاتك…'**
  String get writeYourNote;

  /// No description provided for @continueToStep.
  ///
  /// In ar, this message translates to:
  /// **'كمّل ل{step}'**
  String continueToStep(Object step);

  /// No description provided for @measurementsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} مقاس'**
  String measurementsCount(String count);

  /// No description provided for @noNeedsPicked.
  ///
  /// In ar, this message translates to:
  /// **'مفيش احتياجات متحددة'**
  String get noNeedsPicked;

  /// No description provided for @doorOpening.
  ///
  /// In ar, this message translates to:
  /// **'فتح أبواب'**
  String get doorOpening;

  /// No description provided for @notSet.
  ///
  /// In ar, this message translates to:
  /// **'مش متحدد'**
  String get notSet;

  /// No description provided for @budgetFromTo.
  ///
  /// In ar, this message translates to:
  /// **'من {min} إلى {max}'**
  String budgetFromTo(String min, String max);

  /// No description provided for @editAction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editAction;

  /// No description provided for @addAction.
  ///
  /// In ar, this message translates to:
  /// **'زوّد'**
  String get addAction;

  /// No description provided for @addPhotoLabel.
  ///
  /// In ar, this message translates to:
  /// **'ضيف صورة'**
  String get addPhotoLabel;

  /// No description provided for @quotePageOf.
  ///
  /// In ar, this message translates to:
  /// **'{current} من {total}'**
  String quotePageOf(String current, String total);

  /// No description provided for @quoteCancelledNote.
  ///
  /// In ar, this message translates to:
  /// **'العرض ده ملغي. شوف العروض التانية في الطلب.'**
  String get quoteCancelledNote;

  /// No description provided for @quoteExpiredAskNew.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية العرض. اطلب عرض جديد.'**
  String get quoteExpiredAskNew;

  /// No description provided for @quoteSeveralHint.
  ///
  /// In ar, this message translates to:
  /// **'فيه {count} عروض لك — ده العرض رقم {index}'**
  String quoteSeveralHint(String count, String index);

  /// No description provided for @quoteApproveCancelsOthers.
  ///
  /// In ar, this message translates to:
  /// **'الموافقة على رقم {index} تُلغي {others} · مفيش اعتماد بعد انتهاء الصلاحية'**
  String quoteApproveCancelsOthers(String index, String others);

  /// No description provided for @quoteNoApprovalAfterExpiry.
  ///
  /// In ar, this message translates to:
  /// **'مفيش اعتماد بعد انتهاء الصلاحية'**
  String get quoteNoApprovalAfterExpiry;

  /// No description provided for @quoteApprovalIsFinal.
  ///
  /// In ar, this message translates to:
  /// **'الاعتماد بختم وتاريخ واسمك · مفيش تعديل بعد الإرسال'**
  String get quoteApprovalIsFinal;

  /// No description provided for @quoteAskUpdated.
  ///
  /// In ar, this message translates to:
  /// **'العرض انتهى — اطلب عرض محدّث'**
  String get quoteAskUpdated;

  /// No description provided for @quoteAskChange.
  ///
  /// In ar, this message translates to:
  /// **'مش مناسب؟ اطلب تعديل'**
  String get quoteAskChange;

  /// No description provided for @approveQuoteOf.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد العرض {index} من {count}'**
  String approveQuoteOf(String index, String count);

  /// No description provided for @quotePdfFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نجهّز ملف الـPDF، جرّب تاني.'**
  String get quotePdfFailed;

  /// No description provided for @quoteSheetTitle.
  ///
  /// In ar, this message translates to:
  /// **'عرض سعر {number}'**
  String quoteSheetTitle(String number);

  /// No description provided for @quotesTitle.
  ///
  /// In ar, this message translates to:
  /// **'عروض السعر'**
  String get quotesTitle;

  /// No description provided for @noQuotesYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش عروض على الطلب ده'**
  String get noQuotesYet;

  /// No description provided for @firstQuoteLandsHere.
  ///
  /// In ar, this message translates to:
  /// **'أول ما الورشة تبعت عرض، هتلاقيه هنا.'**
  String get firstQuoteLandsHere;

  /// No description provided for @backToRequest.
  ///
  /// In ar, this message translates to:
  /// **'رجوع للطلب'**
  String get backToRequest;

  /// No description provided for @quoteCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'{count} عروض'**
  String quoteCountLabel(String count);

  /// No description provided for @yourRequestOffers.
  ///
  /// In ar, this message translates to:
  /// **'عروض طلبك'**
  String get yourRequestOffers;

  /// No description provided for @offersExplain.
  ///
  /// In ar, this message translates to:
  /// **'الطلب ممكن يكون ليه أكتر من عرض. افتح العرض اللي عايزه واعتمده — واعتماد أي عرض بيلغي باقي العروض.'**
  String get offersExplain;

  /// No description provided for @eachQuoteApprovedAlone.
  ///
  /// In ar, this message translates to:
  /// **'كل عرض بيتعتمد لوحده، ومفيش اعتماد بعد انتهاء صلاحيته.'**
  String get eachQuoteApprovedAlone;

  /// No description provided for @whenYouApproveRoomQuote.
  ///
  /// In ar, this message translates to:
  /// **'لما تعتمد عرض أوضة'**
  String get whenYouApproveRoomQuote;

  /// No description provided for @quoteStepSealed.
  ///
  /// In ar, this message translates to:
  /// **'العرض ده بيتقفل باسمك، واعتماده بيلغي باقي العروض.'**
  String get quoteStepSealed;

  /// No description provided for @quoteStepDeposit.
  ///
  /// In ar, this message translates to:
  /// **'بتدفع مقدم العرض ده لوحده، وتحسب على إجماليه هو.'**
  String get quoteStepDeposit;

  /// No description provided for @quoteStepComeBack.
  ///
  /// In ar, this message translates to:
  /// **'تقدر ترجع للقايمة في أي وقت وتفتح عرض تاني.'**
  String get quoteStepComeBack;

  /// No description provided for @quoteRowGeneric.
  ///
  /// In ar, this message translates to:
  /// **'العرض'**
  String get quoteRowGeneric;

  /// No description provided for @quoteRowAccepted.
  ///
  /// In ar, this message translates to:
  /// **'اتعتمد · عرض {number}'**
  String quoteRowAccepted(String number);

  /// No description provided for @quoteRowClosed.
  ///
  /// In ar, this message translates to:
  /// **'اتقفل · عرض {number}'**
  String quoteRowClosed(String number);

  /// No description provided for @quoteRowValidUntil.
  ///
  /// In ar, this message translates to:
  /// **'صالح لحد {date}'**
  String quoteRowValidUntil(String date);

  /// No description provided for @quoteLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل العرض دلوقتي'**
  String get quoteLoadFailed;

  /// No description provided for @quoteStageFirst.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى — عند الاعتماد'**
  String get quoteStageFirst;

  /// No description provided for @quoteStageSecond.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الثانية — وقت التصنيع'**
  String get quoteStageSecond;

  /// No description provided for @quoteStageThird.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الثالثة — عند التسليم'**
  String get quoteStageThird;

  /// No description provided for @dueNowLabel.
  ///
  /// In ar, this message translates to:
  /// **'المطلوب دلوقتي'**
  String get dueNowLabel;

  /// No description provided for @statusApproved.
  ///
  /// In ar, this message translates to:
  /// **'معتمد'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get statusRejected;

  /// No description provided for @statusClosed.
  ///
  /// In ar, this message translates to:
  /// **'اتقفل'**
  String get statusClosed;

  /// No description provided for @statusExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهى'**
  String get statusExpired;

  /// No description provided for @statusNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get statusNew;

  /// No description provided for @fastestOption.
  ///
  /// In ar, this message translates to:
  /// **'الأسرع'**
  String get fastestOption;

  /// No description provided for @quoteApprovedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم اعتماد عرضك'**
  String get quoteApprovedTitle;

  /// No description provided for @quoteApprovedLine.
  ///
  /// In ar, this message translates to:
  /// **'العرض {number} اتاعتمد باسمك. باقي خطوة واحدة عشان نبدأ التنفيذ.'**
  String quoteApprovedLine(String number);

  /// No description provided for @firstPaymentDue.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى المطلوبة'**
  String get firstPaymentDue;

  /// No description provided for @ofTotal.
  ///
  /// In ar, this message translates to:
  /// **'من إجمالي'**
  String get ofTotal;

  /// No description provided for @restOnDelivery.
  ///
  /// In ar, this message translates to:
  /// **'الباقي عند التسليم'**
  String get restOnDelivery;

  /// No description provided for @afterFirstPayment.
  ///
  /// In ar, this message translates to:
  /// **'بعد ما توصل الدفعة الأولى'**
  String get afterFirstPayment;

  /// No description provided for @afterFirstStep1.
  ///
  /// In ar, this message translates to:
  /// **'طلبك بيدخل على خط التصنيع.'**
  String get afterFirstStep1;

  /// No description provided for @afterFirstStep2.
  ///
  /// In ar, this message translates to:
  /// **'بيوصلك صور لمراحل التصنيع.'**
  String get afterFirstStep2;

  /// No description provided for @afterFirstStep3.
  ///
  /// In ar, this message translates to:
  /// **'التركيب والضمان بيبدأ من يوم التسليم.'**
  String get afterFirstStep3;

  /// No description provided for @sealedQuoteSaved.
  ///
  /// In ar, this message translates to:
  /// **'نسخة العرض بالختم محفوظة في «طلباتي».'**
  String get sealedQuoteSaved;

  /// No description provided for @openTheRequest.
  ///
  /// In ar, this message translates to:
  /// **'افتح الطلب'**
  String get openTheRequest;

  /// No description provided for @payFirstPayment.
  ///
  /// In ar, this message translates to:
  /// **'ادفع الدفعة الأولى'**
  String get payFirstPayment;

  /// No description provided for @payLater.
  ///
  /// In ar, this message translates to:
  /// **'أدفع بعدين'**
  String get payLater;

  /// No description provided for @approvedStamp.
  ///
  /// In ar, this message translates to:
  /// **'تم الاعتماد'**
  String get approvedStamp;

  /// No description provided for @quoteExpiredSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك للورشة. هيبعتولك عرض محدّث بنفس البنود.'**
  String get quoteExpiredSent;

  /// No description provided for @thisQuoteExpired.
  ///
  /// In ar, this message translates to:
  /// **'العرض ده انتهى'**
  String get thisQuoteExpired;

  /// No description provided for @quoteExpiredBecause.
  ///
  /// In ar, this message translates to:
  /// **'العرض كان صالح لحد {date}. بعد المدة دي الأسعار بتتغير مع أسعار الخامات، فمش بنقدر نأكده زي ما هو.'**
  String quoteExpiredBecause(String date);

  /// No description provided for @quoteWasExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحيته'**
  String get quoteWasExpired;

  /// No description provided for @quoteIssuedOn.
  ///
  /// In ar, this message translates to:
  /// **'صدر في'**
  String get quoteIssuedOn;

  /// No description provided for @quoteWasValidUntil.
  ///
  /// In ar, this message translates to:
  /// **'كان صالح لحد'**
  String get quoteWasValidUntil;

  /// No description provided for @quoteTotalAtIssue.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي وقت الإصدار'**
  String get quoteTotalAtIssue;

  /// No description provided for @whatYouCanDo.
  ///
  /// In ar, this message translates to:
  /// **'تقدر تعمل إيه'**
  String get whatYouCanDo;

  /// No description provided for @askUpdatedExplain.
  ///
  /// In ar, this message translates to:
  /// **'اطلب عرض محدّث، هيراجعوا الأسعار وهيبعتلك نفس البنود بسعر اليوم في عرض جديد.'**
  String get askUpdatedExplain;

  /// No description provided for @askUpdatedQuote.
  ///
  /// In ar, this message translates to:
  /// **'اطلب عرض محدّث'**
  String get askUpdatedQuote;

  /// No description provided for @talkToTeam.
  ///
  /// In ar, this message translates to:
  /// **'كلّم الفريق'**
  String get talkToTeam;

  /// No description provided for @requestStillThere.
  ///
  /// In ar, this message translates to:
  /// **'طلبك نفسه لسه موجود، مفيش حاجة اتلغت.'**
  String get requestStillThere;

  /// No description provided for @quoteRowValidOffer.
  ///
  /// In ar, this message translates to:
  /// **'عرض {number}'**
  String quoteRowValidOffer(String number);

  /// No description provided for @changeRequestTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب تعديل'**
  String get changeRequestTitle;

  /// No description provided for @changeRequestHeading.
  ///
  /// In ar, this message translates to:
  /// **'عايز تعدّل حاجة في العرض؟'**
  String get changeRequestHeading;

  /// No description provided for @changeRequestIntro.
  ///
  /// In ar, this message translates to:
  /// **'قولنا إيه اللي مش مناسب، وفريق عمران هيعتلك عرض معدّل. العرض الحالي هيفضل شغال لحد ما توصل النسخة الجديدة.'**
  String get changeRequestIntro;

  /// No description provided for @whatToChange.
  ///
  /// In ar, this message translates to:
  /// **'التعديل في إيه؟'**
  String get whatToChange;

  /// No description provided for @writeDetails.
  ///
  /// In ar, this message translates to:
  /// **'اكتب التفاصيل'**
  String get writeDetails;

  /// No description provided for @changeDetailsHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: الدوالب عايزه بلون أفتح، وممكن أشيل الترسيحة وأسيب السرير بس. تقدر تكتب أي تفاصيل تساعدنا نحسب صح.'**
  String get changeDetailsHint;

  /// No description provided for @whatHappensNext.
  ///
  /// In ar, this message translates to:
  /// **'اللي هيحصل بعد كده'**
  String get whatHappensNext;

  /// No description provided for @changeStep1.
  ///
  /// In ar, this message translates to:
  /// **'طلبك بيوصل لفريق عمران مع العرض الحالي.'**
  String get changeStep1;

  /// No description provided for @changeStep2.
  ///
  /// In ar, this message translates to:
  /// **'يراجعوا التعديل ويحسبوا السعر الجديد.'**
  String get changeStep2;

  /// No description provided for @changeStep3.
  ///
  /// In ar, this message translates to:
  /// **'يوصلك عرض جديد وتقدر تقارن وتأكد.'**
  String get changeStep3;

  /// No description provided for @currentOfferOpenUntil.
  ///
  /// In ar, this message translates to:
  /// **'العرض الحالي لسه شغال، تقدر تأكده في أي وقت قبل {date}.'**
  String currentOfferOpenUntil(String date);

  /// No description provided for @dontWantOffer.
  ///
  /// In ar, this message translates to:
  /// **'مش عايز العرض خالص؟ ارفضه'**
  String get dontWantOffer;

  /// No description provided for @sendChangeRequest.
  ///
  /// In ar, this message translates to:
  /// **'ابعت طلب التعديل'**
  String get sendChangeRequest;

  /// No description provided for @backToOffer.
  ///
  /// In ar, this message translates to:
  /// **'رجوع للعرض'**
  String get backToOffer;

  /// No description provided for @rejectQuoteTitle.
  ///
  /// In ar, this message translates to:
  /// **'ترفض العرض؟'**
  String get rejectQuoteTitle;

  /// No description provided for @rejectQuoteMessage.
  ///
  /// In ar, this message translates to:
  /// **'لو رفضت، العرض ده بيتقفل. تقدر تطلب عرض جديد في أي وقت.'**
  String get rejectQuoteMessage;

  /// No description provided for @rejectQuote.
  ///
  /// In ar, this message translates to:
  /// **'ارفض العرض'**
  String get rejectQuote;

  /// No description provided for @changeRequestEmpty.
  ///
  /// In ar, this message translates to:
  /// **'قولنا إيه اللي عايز تعدّله الأول.'**
  String get changeRequestEmpty;

  /// No description provided for @changeRequestSent.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك. هيراجعوا ويبعتولك عرض جديد بنفس البنود.'**
  String get changeRequestSent;

  /// No description provided for @quoteRejected.
  ///
  /// In ar, this message translates to:
  /// **'اتقفل العرض. تقدر تطلب عرض جديد في أي وقت.'**
  String get quoteRejected;

  /// No description provided for @newQuoteArrived.
  ///
  /// In ar, this message translates to:
  /// **'عرض سعر جديد'**
  String get newQuoteArrived;

  /// No description provided for @quoteReadyToReview.
  ///
  /// In ar, this message translates to:
  /// **'عرضك جاهز للمراجعة'**
  String get quoteReadyToReview;

  /// No description provided for @quoteArrivalIntro.
  ///
  /// In ar, this message translates to:
  /// **'فريق عمران راجع طلبك وحسب السعر. بص على البنود والمواصفات، ولو كل حاجة تمام أكده عشان نبدأ التنفيذ.'**
  String get quoteArrivalIntro;

  /// No description provided for @readyToReview.
  ///
  /// In ar, this message translates to:
  /// **'جاهز للمراجعة'**
  String get readyToReview;

  /// No description provided for @quoteDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ العرض'**
  String get quoteDate;

  /// No description provided for @itemsLabel.
  ///
  /// In ar, this message translates to:
  /// **'البنود'**
  String get itemsLabel;

  /// No description provided for @itemsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} بند'**
  String itemsCount(String count);

  /// No description provided for @quoteValidUntil.
  ///
  /// In ar, this message translates to:
  /// **'صالح لحد'**
  String get quoteValidUntil;

  /// No description provided for @quoteTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي العرض'**
  String get quoteTotal;

  /// No description provided for @paymentsLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات'**
  String get paymentsLabel;

  /// No description provided for @notSplitYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه متقسمتش'**
  String get notSplitYet;

  /// No description provided for @whatYouCanDoHere.
  ///
  /// In ar, this message translates to:
  /// **'تقدر تعمل إيه هنا'**
  String get whatYouCanDoHere;

  /// No description provided for @arrivalHint1.
  ///
  /// In ar, this message translates to:
  /// **'راجع البنود والمواصفات والضمان قبل ما تقرر'**
  String get arrivalHint1;

  /// No description provided for @arrivalHint2.
  ///
  /// In ar, this message translates to:
  /// **'اطلب تعديل على السعر أو الخامة قبل التأكيد'**
  String get arrivalHint2;

  /// No description provided for @arrivalHint3.
  ///
  /// In ar, this message translates to:
  /// **'أكد العرض وادفع الدفعة الأولى عشان نبدأ'**
  String get arrivalHint3;

  /// No description provided for @seeTheQuote.
  ///
  /// In ar, this message translates to:
  /// **'شوف العرض'**
  String get seeTheQuote;

  /// No description provided for @openTheQuote.
  ///
  /// In ar, this message translates to:
  /// **'افتح عرض السعر'**
  String get openTheQuote;

  /// No description provided for @notNow.
  ///
  /// In ar, this message translates to:
  /// **'مش دلوقتي'**
  String get notNow;

  /// No description provided for @payVodafoneCash.
  ///
  /// In ar, this message translates to:
  /// **'فودافون كاش'**
  String get payVodafoneCash;

  /// No description provided for @payVodafoneCashNote.
  ///
  /// In ar, this message translates to:
  /// **'تحويل فوري من المحفظة'**
  String get payVodafoneCashNote;

  /// No description provided for @payInstapay.
  ///
  /// In ar, this message translates to:
  /// **'إنستاباي'**
  String get payInstapay;

  /// No description provided for @payInstapayNote.
  ///
  /// In ar, this message translates to:
  /// **'من حسابك البنكي'**
  String get payInstapayNote;

  /// No description provided for @payCashWorkshop.
  ///
  /// In ar, this message translates to:
  /// **'كاش في الورشة'**
  String get payCashWorkshop;

  /// No description provided for @payCashWorkshopNote.
  ///
  /// In ar, this message translates to:
  /// **'بعد المعاينة والاتفاق النهائي'**
  String get payCashWorkshopNote;

  /// No description provided for @errQuoteNotSplit.
  ///
  /// In ar, this message translates to:
  /// **'العرض لسه مش متقسم دفعات. كلّم الفريق.'**
  String get errQuoteNotSplit;

  /// No description provided for @errAcceptTermsFirst.
  ///
  /// In ar, this message translates to:
  /// **'لازم توافق على الشروط الأول.'**
  String get errAcceptTermsFirst;

  /// No description provided for @errSplitUnder.
  ///
  /// In ar, this message translates to:
  /// **'النسب لازم تجمع ١٠٠٪، الناقص {missing}٪. كلّم الفريق.'**
  String errSplitUnder(String missing);

  /// No description provided for @errSplitOver.
  ///
  /// In ar, this message translates to:
  /// **'النسب تعدّت ١٠٠٪. كلّم الفريق.'**
  String get errSplitOver;

  /// No description provided for @closeSheet.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get closeSheet;

  /// No description provided for @confirmTheRequest.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الطلب'**
  String get confirmTheRequest;

  /// No description provided for @payFirstToStart.
  ///
  /// In ar, this message translates to:
  /// **'هتدفع الدفعة الأولى دلوقتي عشان نبدأ التنفيذ.'**
  String get payFirstToStart;

  /// No description provided for @firstOfThree.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى من {count} دفعات · من إجمالي {total}'**
  String firstOfThree(String count, String total);

  /// No description provided for @agreeToTerms.
  ///
  /// In ar, this message translates to:
  /// **'أوافق على شروط التنفيذ والاستبدال'**
  String get agreeToTerms;

  /// No description provided for @payFirstAndStart.
  ///
  /// In ar, this message translates to:
  /// **'ادفع الدفعة الأولى وابدأ التنفيذ'**
  String get payFirstAndStart;

  /// No description provided for @errSplitWrongBlock.
  ///
  /// In ar, this message translates to:
  /// **'نسب الدفعات في العرض مش مظبوطة، فمش هينفع نبدأ التنفيذ قبل ما الورشة تظبطها.'**
  String get errSplitWrongBlock;

  /// No description provided for @errSplitMissingBlock.
  ///
  /// In ar, this message translates to:
  /// **'العرض لسه مش متقسم دفعات، فمش هينفع نبدأ التنفيذ قبل ما الورشة تكتب نسب الدفعات.'**
  String get errSplitMissingBlock;

  /// No description provided for @talkToTeamInChat.
  ///
  /// In ar, this message translates to:
  /// **'كلّم الفريق في المحادثة'**
  String get talkToTeamInChat;

  /// No description provided for @confirmTermsPrefix.
  ///
  /// In ar, this message translates to:
  /// **'بالتأكيد أنت موافق على شروط التنفيذ و'**
  String get confirmTermsPrefix;

  /// No description provided for @confirmTermsBold.
  ///
  /// In ar, this message translates to:
  /// **'الاستبدال.'**
  String get confirmTermsBold;

  /// No description provided for @confirmTermsSuffix.
  ///
  /// In ar, this message translates to:
  /// **'\nهيوصلك إيصال الدفع على الواتساب فورًا.'**
  String get confirmTermsSuffix;

  /// No description provided for @currencyEgpShort.
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get currencyEgpShort;

  /// No description provided for @quoteRowExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهى · عرض {number}'**
  String quoteRowExpired(String number);

  /// No description provided for @docOfferNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم العرض {number}'**
  String docOfferNumber(String number);

  /// No description provided for @docDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ {date}'**
  String docDate(String date);

  /// No description provided for @docValidUntil.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية حتى {date}'**
  String docValidUntil(String date);

  /// No description provided for @docTitle.
  ///
  /// In ar, this message translates to:
  /// **'عرض سعر'**
  String get docTitle;

  /// No description provided for @docClientData.
  ///
  /// In ar, this message translates to:
  /// **'بيانات العميل'**
  String get docClientData;

  /// No description provided for @docOfferData.
  ///
  /// In ar, this message translates to:
  /// **'بيانات العرض'**
  String get docOfferData;

  /// No description provided for @docName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get docName;

  /// No description provided for @docMobile.
  ///
  /// In ar, this message translates to:
  /// **'الموبايل'**
  String get docMobile;

  /// No description provided for @docAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get docAddress;

  /// No description provided for @docUnit.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة'**
  String get docUnit;

  /// No description provided for @docExecutionPeriod.
  ///
  /// In ar, this message translates to:
  /// **'مدة التنفيذ'**
  String get docExecutionPeriod;

  /// No description provided for @docWarranty.
  ///
  /// In ar, this message translates to:
  /// **'الضمان'**
  String get docWarranty;

  /// No description provided for @docPayments.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات'**
  String get docPayments;

  /// No description provided for @docMaterials.
  ///
  /// In ar, this message translates to:
  /// **'الخامات المستخدمة'**
  String get docMaterials;

  /// No description provided for @docMaterial.
  ///
  /// In ar, this message translates to:
  /// **'الخامة'**
  String get docMaterial;

  /// No description provided for @docCode.
  ///
  /// In ar, this message translates to:
  /// **'الكود'**
  String get docCode;

  /// No description provided for @docKind.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get docKind;

  /// No description provided for @docUnitTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الوحدة'**
  String get docUnitTotal;

  /// No description provided for @docPayFirst.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى عند الاعتماد ({percent})'**
  String docPayFirst(String percent);

  /// No description provided for @docPayMaking.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الثانية وقت التصنيع ({percent})'**
  String docPayMaking(String percent);

  /// No description provided for @docPayDelivery.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الثالثة عند التسليم ({percent})'**
  String docPayDelivery(String percent);

  /// No description provided for @docDepositDue.
  ///
  /// In ar, this message translates to:
  /// **'المقدم المطلوب ({percent})'**
  String docDepositDue(String percent);

  /// No description provided for @docBalanceAfterDeposit.
  ///
  /// In ar, this message translates to:
  /// **'الباقي بعد المقدم'**
  String get docBalanceAfterDeposit;

  /// No description provided for @docNotIncluded.
  ///
  /// In ar, this message translates to:
  /// **'غير مشمول: '**
  String get docNotIncluded;

  /// No description provided for @docItemsSection.
  ///
  /// In ar, this message translates to:
  /// **'البنود'**
  String get docItemsSection;

  /// No description provided for @docItemsContinued.
  ///
  /// In ar, this message translates to:
  /// **'البنود — تابع'**
  String get docItemsContinued;

  /// No description provided for @docItemsColName.
  ///
  /// In ar, this message translates to:
  /// **'البند'**
  String get docItemsColName;

  /// No description provided for @docItemsColBasis.
  ///
  /// In ar, this message translates to:
  /// **'البيان'**
  String get docItemsColBasis;

  /// No description provided for @docItemsColPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get docItemsColPrice;

  /// No description provided for @docStatusDraft.
  ///
  /// In ar, this message translates to:
  /// **'مسودة'**
  String get docStatusDraft;

  /// No description provided for @docStatusSent.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get docStatusSent;

  /// No description provided for @docStatusAccepted.
  ///
  /// In ar, this message translates to:
  /// **'معتمد'**
  String get docStatusAccepted;

  /// No description provided for @docStatusRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get docStatusRejected;

  /// No description provided for @docStatusExpired.
  ///
  /// In ar, this message translates to:
  /// **'منتهي'**
  String get docStatusExpired;

  /// No description provided for @docStatusSuperseded.
  ///
  /// In ar, this message translates to:
  /// **'مستبدل'**
  String get docStatusSuperseded;

  /// No description provided for @docStatusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get docStatusCancelled;

  /// No description provided for @docPricingConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'تسعير مؤكد'**
  String get docPricingConfirmed;

  /// No description provided for @docPricingEstimate.
  ///
  /// In ar, this message translates to:
  /// **'تسعير تقديري'**
  String get docPricingEstimate;

  /// No description provided for @docPreviousOffers.
  ///
  /// In ar, this message translates to:
  /// **'العروض السابقة: '**
  String get docPreviousOffers;

  /// No description provided for @docOfferHistory.
  ///
  /// In ar, this message translates to:
  /// **'سجل العروض: '**
  String get docOfferHistory;

  /// No description provided for @docForOmranSignature.
  ///
  /// In ar, this message translates to:
  /// **'عن عمران — التوقيع'**
  String get docForOmranSignature;

  /// No description provided for @docClientSignature.
  ///
  /// In ar, this message translates to:
  /// **'توقيع العميل — الموافقة'**
  String get docClientSignature;

  /// No description provided for @docSealNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم {number}'**
  String docSealNumber(String number);

  /// No description provided for @docPhoneSuffix.
  ///
  /// In ar, this message translates to:
  /// **' · تليفون: {phones}'**
  String docPhoneSuffix(String phones);

  /// No description provided for @quoteShareSubject.
  ///
  /// In ar, this message translates to:
  /// **'عرض السعر'**
  String get quoteShareSubject;

  /// No description provided for @docPageOf.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {page} من {total}'**
  String docPageOf(String page, String total);

  /// No description provided for @paidLabel.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع'**
  String get paidLabel;

  /// No description provided for @remainingLabel.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get remainingLabel;

  /// No description provided for @paidTotalLabel.
  ///
  /// In ar, this message translates to:
  /// **'المدفوع'**
  String get paidTotalLabel;

  /// No description provided for @orderTotalLabel.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الطلب'**
  String get orderTotalLabel;

  /// No description provided for @upcomingPayments.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات القادمة'**
  String get upcomingPayments;

  /// No description provided for @recordedPayments.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات المسجلة'**
  String get recordedPayments;

  /// No description provided for @noPaymentsYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش دفعات على الطلب ده.'**
  String get noPaymentsYet;

  /// No description provided for @paymentsProtected.
  ///
  /// In ar, this message translates to:
  /// **'المدفوعات موثقة ومحمية بالكامل'**
  String get paymentsProtected;

  /// No description provided for @refundsLabel.
  ///
  /// In ar, this message translates to:
  /// **'استردادات'**
  String get refundsLabel;

  /// No description provided for @refundRow.
  ///
  /// In ar, this message translates to:
  /// **'استرداد · {title}'**
  String refundRow(String title);

  /// No description provided for @proofUploadedRef.
  ///
  /// In ar, this message translates to:
  /// **'إثبات مرفوع · رقم العملية {reference}'**
  String proofUploadedRef(String reference);

  /// No description provided for @proofUploadedNoRef.
  ///
  /// In ar, this message translates to:
  /// **'إثبات مرفوع · الرقم لسه ما اتسجّلش'**
  String get proofUploadedNoRef;

  /// No description provided for @seeProofImage.
  ///
  /// In ar, this message translates to:
  /// **'شوف صورة الإثبات'**
  String get seeProofImage;

  /// No description provided for @proofRejectedUploadAgain.
  ///
  /// In ar, this message translates to:
  /// **'الإثبات اترفض — ارفع واحد تاني'**
  String get proofRejectedUploadAgain;

  /// No description provided for @rejectedReason.
  ///
  /// In ar, this message translates to:
  /// **'مرفوضة: {reason}'**
  String rejectedReason(String reason);

  /// No description provided for @uploadAnotherProof.
  ///
  /// In ar, this message translates to:
  /// **'ارفع إثبات تاني'**
  String get uploadAnotherProof;

  /// No description provided for @proofUploadedChangeIt.
  ///
  /// In ar, this message translates to:
  /// **'إثبات مرفوع — ارفع غيره'**
  String get proofUploadedChangeIt;

  /// No description provided for @orPayCashWorkshop.
  ///
  /// In ar, this message translates to:
  /// **'أو ادفع كاش في الورشة'**
  String get orPayCashWorkshop;

  /// No description provided for @paidOnDate.
  ///
  /// In ar, this message translates to:
  /// **'اتدفعت في {date}'**
  String paidOnDate(String date);

  /// No description provided for @transferReferenceLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم عملية التحويل'**
  String get transferReferenceLabel;

  /// No description provided for @proofUploadedNoNumberYet.
  ///
  /// In ar, this message translates to:
  /// **'الإثبات مرفوع، والرقم لسه ما اتسجلش'**
  String get proofUploadedNoNumberYet;

  /// No description provided for @proofStateLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإثبات: {state}'**
  String proofStateLabel(String state);

  /// No description provided for @cannotOpenProofImage.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح صورة الإثبات دلوقتي، جرّب تاني.'**
  String get cannotOpenProofImage;

  /// No description provided for @cashAtWorkshopTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدفع كاش في الورشة'**
  String get cashAtWorkshopTitle;

  /// No description provided for @cashAtWorkshopBody.
  ///
  /// In ar, this message translates to:
  /// **'منتظرين زيارتك في الورشة.'**
  String get cashAtWorkshopBody;

  /// No description provided for @transferTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرسال التحويل'**
  String get transferTitle;

  /// No description provided for @noTransferRecorded.
  ///
  /// In ar, this message translates to:
  /// **'مفيش تحويل مسجل'**
  String get noTransferRecorded;

  /// No description provided for @noPaymentLinked.
  ///
  /// In ar, this message translates to:
  /// **'مفيش دفعة مربوطة بالطلب ده دلوقتي. افتح صفحة دفعات الطلب وشوف المطلوب منك.'**
  String get noPaymentLinked;

  /// No description provided for @cashRegistered.
  ///
  /// In ar, this message translates to:
  /// **'سجّلنا إنك هتدفع كاش في الورشة'**
  String get cashRegistered;

  /// No description provided for @transferUploaded.
  ///
  /// In ar, this message translates to:
  /// **'تم رفع التحويل'**
  String get transferUploaded;

  /// No description provided for @stillNeedTransferImage.
  ///
  /// In ar, this message translates to:
  /// **'لسه محتاج ترفع صورة التحويل'**
  String get stillNeedTransferImage;

  /// No description provided for @cashAtPickup.
  ///
  /// In ar, this message translates to:
  /// **'هتدفع في الورشة وقت الاستلام، ومش محتاج ترفع أي حاجة.'**
  String get cashAtPickup;

  /// No description provided for @reviewingTransfer.
  ///
  /// In ar, this message translates to:
  /// **'بنراجع التحويل وبنأكدلك في أقرب وقت، غالبًا خلال {hours} ساعة'**
  String reviewingTransfer(String hours);

  /// No description provided for @noImageCannotConfirm.
  ///
  /// In ar, this message translates to:
  /// **'من غير صورة التحويل مش قادرين نأكد الدفعة.'**
  String get noImageCannotConfirm;

  /// No description provided for @amountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get amountLabel;

  /// No description provided for @methodLabel.
  ///
  /// In ar, this message translates to:
  /// **'الطريقة'**
  String get methodLabel;

  /// No description provided for @orderNumberLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الطلب'**
  String get orderNumberLabel;

  /// No description provided for @backToRequestShort.
  ///
  /// In ar, this message translates to:
  /// **'رجوع للطلب'**
  String get backToRequestShort;

  /// No description provided for @talkOnWhatsapp.
  ///
  /// In ar, this message translates to:
  /// **'كلّمنا على واتساب'**
  String get talkOnWhatsapp;

  /// No description provided for @photosPermissionNeeded.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق محتاج إذن الصور. افتح إعدادات الموبايل واسمح بيه.'**
  String get photosPermissionNeeded;

  /// No description provided for @cannotOpenPhotos.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح صور الموبايل، جرّب تاني.'**
  String get cannotOpenPhotos;

  /// No description provided for @uploadTransferImage.
  ///
  /// In ar, this message translates to:
  /// **'ارفع صورة التحويل'**
  String get uploadTransferImage;

  /// No description provided for @tapToUploadTransfer.
  ///
  /// In ar, this message translates to:
  /// **'اضغط وارفع صورة التحويل'**
  String get tapToUploadTransfer;

  /// No description provided for @oneImageOnly.
  ///
  /// In ar, this message translates to:
  /// **'تقدر ترفع صورة واحدة'**
  String get oneImageOnly;

  /// No description provided for @removeImage.
  ///
  /// In ar, this message translates to:
  /// **'شيل الصورة'**
  String get removeImage;

  /// No description provided for @transferRefOptional.
  ///
  /// In ar, this message translates to:
  /// **'رقم عملية التحويل (اختياري)'**
  String get transferRefOptional;

  /// No description provided for @sendProof.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الإثبات'**
  String get sendProof;

  /// No description provided for @noPaymentDue.
  ///
  /// In ar, this message translates to:
  /// **'مفيش دفعة مستحقة'**
  String get noPaymentDue;

  /// No description provided for @noAmountDueNow.
  ///
  /// In ar, this message translates to:
  /// **'مفيش مبلغ مطلوب على الطلب ده دلوقتي. أي دفعة جديدة هتظهر في صفحة دفعات الطلب.'**
  String get noAmountDueNow;

  /// No description provided for @amountDueLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ المطلوب'**
  String get amountDueLabel;

  /// No description provided for @payFirstOnApproval.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى عند الاعتماد'**
  String get payFirstOnApproval;

  /// No description provided for @payManufacturing.
  ///
  /// In ar, this message translates to:
  /// **'دفعة التصنيع'**
  String get payManufacturing;

  /// No description provided for @payDelivery.
  ///
  /// In ar, this message translates to:
  /// **'دفعة التسليم'**
  String get payDelivery;

  /// No description provided for @paymentDueGeneric.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة المطلوبة'**
  String get paymentDueGeneric;

  /// No description provided for @afterTransferUpload.
  ///
  /// In ar, this message translates to:
  /// **'بعد ما تحوّل، ارفع صورة التحويل عشان نراجعها ونأكد الدفعة.'**
  String get afterTransferUpload;

  /// No description provided for @walletLabel.
  ///
  /// In ar, this message translates to:
  /// **'محفظة إلكترونية'**
  String get walletLabel;

  /// No description provided for @statementLabel.
  ///
  /// In ar, this message translates to:
  /// **'البيان'**
  String get statementLabel;

  /// No description provided for @firstPaymentStatement.
  ///
  /// In ar, this message translates to:
  /// **'دفعة أولى'**
  String get firstPaymentStatement;

  /// No description provided for @openVodafoneToSend.
  ///
  /// In ar, this message translates to:
  /// **'افتح تطبيق فودافون كاش وحوّل المبلغ'**
  String get openVodafoneToSend;

  /// No description provided for @openInstapayToSend.
  ///
  /// In ar, this message translates to:
  /// **'افتح تطبيق إنستاباي وحوّل المبلغ'**
  String get openInstapayToSend;

  /// No description provided for @putOrderNumberInNotes.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم الطلب في خانة الملاحظات'**
  String get putOrderNumberInNotes;

  /// No description provided for @uploadTransferToReview.
  ///
  /// In ar, this message translates to:
  /// **'ارفع صورة التحويل عشان نراجعها'**
  String get uploadTransferToReview;

  /// No description provided for @copied.
  ///
  /// In ar, this message translates to:
  /// **'تم النسخ'**
  String get copied;

  /// No description provided for @transferRefHint.
  ///
  /// In ar, this message translates to:
  /// **'الرقم اللي ظهر لك في تطبيق البنك أو المحفظة'**
  String get transferRefHint;

  /// No description provided for @transferInstructions.
  ///
  /// In ar, this message translates to:
  /// **'تعليمات التحويل'**
  String get transferInstructions;

  /// No description provided for @transferTo.
  ///
  /// In ar, this message translates to:
  /// **'حوّل على'**
  String get transferTo;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الدفع'**
  String get paymentMethodLabel;

  /// No description provided for @clearImageHint.
  ///
  /// In ar, this message translates to:
  /// **'صورة واضحة فيها المبلغ والتاريخ'**
  String get clearImageHint;

  /// No description provided for @confirmTransfer.
  ///
  /// In ar, this message translates to:
  /// **'أكد التحويل'**
  String get confirmTransfer;

  /// No description provided for @receiptTitle.
  ///
  /// In ar, this message translates to:
  /// **'إيصال دفع'**
  String get receiptTitle;

  /// No description provided for @receiptSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'دفعة على حساب طلب تصنيع'**
  String get receiptSubtitle;

  /// No description provided for @receiptNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الإيصال'**
  String get receiptNumber;

  /// No description provided for @statusTextLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get statusTextLabel;

  /// No description provided for @paidStatus.
  ///
  /// In ar, this message translates to:
  /// **'مدفوعة'**
  String get paidStatus;

  /// No description provided for @dateLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get dateLabel;

  /// No description provided for @amountPaid.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ المدفوع'**
  String get amountPaid;

  /// No description provided for @clientLabel.
  ///
  /// In ar, this message translates to:
  /// **'العميل'**
  String get clientLabel;

  /// No description provided for @paymentKindLabel.
  ///
  /// In ar, this message translates to:
  /// **'نوع الدفعة'**
  String get paymentKindLabel;

  /// No description provided for @remainingAfterPayment.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي بعد الدفعة'**
  String get remainingAfterPayment;

  /// No description provided for @receiptFooterNote.
  ///
  /// In ar, this message translates to:
  /// **'إيصال إلكتروني صادر من تطبيق عمران، مش فاتورة ضريبية.'**
  String get receiptFooterNote;

  /// No description provided for @receiptKindFirst.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى'**
  String get receiptKindFirst;

  /// No description provided for @receiptKindMaking.
  ///
  /// In ar, this message translates to:
  /// **'دفعة التصنيع'**
  String get receiptKindMaking;

  /// No description provided for @receiptKindDelivery.
  ///
  /// In ar, this message translates to:
  /// **'دفعة التسليم'**
  String get receiptKindDelivery;

  /// No description provided for @receiptKindFinal.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة النهائية'**
  String get receiptKindFinal;

  /// No description provided for @receiptKindGeneric.
  ///
  /// In ar, this message translates to:
  /// **'دفعة'**
  String get receiptKindGeneric;

  /// No description provided for @notRecorded.
  ///
  /// In ar, this message translates to:
  /// **'مش متسجلة'**
  String get notRecorded;

  /// No description provided for @cashMethod.
  ///
  /// In ar, this message translates to:
  /// **'كاش'**
  String get cashMethod;

  /// No description provided for @bankTransfer.
  ///
  /// In ar, this message translates to:
  /// **'تحويل بنكي'**
  String get bankTransfer;

  /// No description provided for @receiptPrepareFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نجهّز الإيصال، جرّب تاني.'**
  String get receiptPrepareFailed;

  /// No description provided for @receiptLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الإيصال'**
  String get receiptLoadFailed;

  /// No description provided for @shareLabel.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get shareLabel;

  /// No description provided for @stateDue.
  ///
  /// In ar, this message translates to:
  /// **'مستحقة'**
  String get stateDue;

  /// No description provided for @stateUnderReview.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار تأكيد الورشة'**
  String get stateUnderReview;

  /// No description provided for @statePaid.
  ///
  /// In ar, this message translates to:
  /// **'مدفوعة'**
  String get statePaid;

  /// No description provided for @stateRejected.
  ///
  /// In ar, this message translates to:
  /// **'محتاج ترفع تاني'**
  String get stateRejected;

  /// No description provided for @stateCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغية'**
  String get stateCancelled;

  /// No description provided for @stateApproved.
  ///
  /// In ar, this message translates to:
  /// **'مقبول'**
  String get stateApproved;

  /// No description provided for @reviewQuoteRequested.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك للفني، هيبعتلك عرض السعر'**
  String get reviewQuoteRequested;

  /// No description provided for @whyNotApproving.
  ///
  /// In ar, this message translates to:
  /// **'ليه مش موافق؟'**
  String get whyNotApproving;

  /// No description provided for @writeWhatIsOff.
  ///
  /// In ar, this message translates to:
  /// **'اكتب للموظف إيه اللي مش مناسب'**
  String get writeWhatIsOff;

  /// No description provided for @sendReply.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الرد'**
  String get sendReply;

  /// No description provided for @requestNumberRef.
  ///
  /// In ar, this message translates to:
  /// **'طلب رقم {ref}'**
  String requestNumberRef(String ref);

  /// No description provided for @loadingReview.
  ///
  /// In ar, this message translates to:
  /// **'بنحمّل المراجعة…'**
  String get loadingReview;

  /// No description provided for @cannotLoadReview.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل المراجعة'**
  String get cannotLoadReview;

  /// No description provided for @reviewInProgressBody.
  ///
  /// In ar, this message translates to:
  /// **'الورشة بتراجع طلبك دلوقتي. أول ما تخلص هتشوف ملاحظات الفريق هنا.'**
  String get reviewInProgressBody;

  /// No description provided for @reviewTakesAbout.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة بتاخد حوالي {hours}.'**
  String reviewTakesAbout(String hours);

  /// No description provided for @underReview.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get underReview;

  /// No description provided for @workshopStillReviewing.
  ///
  /// In ar, this message translates to:
  /// **'الورشة لسه بتراجع طلبك'**
  String get workshopStillReviewing;

  /// No description provided for @stageReceived.
  ///
  /// In ar, this message translates to:
  /// **'الاستلام'**
  String get stageReceived;

  /// No description provided for @stageReceivedBody.
  ///
  /// In ar, this message translates to:
  /// **'استلمنا طلبك'**
  String get stageReceivedBody;

  /// No description provided for @stageReviewBody.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة الفنية'**
  String get stageReviewBody;

  /// No description provided for @stageQuote.
  ///
  /// In ar, this message translates to:
  /// **'العرض'**
  String get stageQuote;

  /// No description provided for @stageQuoteBody.
  ///
  /// In ar, this message translates to:
  /// **'عرض السعر'**
  String get stageQuoteBody;

  /// No description provided for @whatWeGotFromYou.
  ///
  /// In ar, this message translates to:
  /// **'إيه اللي وصلنا منك'**
  String get whatWeGotFromYou;

  /// No description provided for @piecesLabel.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطعة'**
  String piecesLabel(String count);

  /// No description provided for @pieceLabel.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطعة'**
  String pieceLabel(String count);

  /// No description provided for @photosLabel.
  ///
  /// In ar, this message translates to:
  /// **'صور'**
  String get photosLabel;

  /// No description provided for @reviewBeforeProduction.
  ///
  /// In ar, this message translates to:
  /// **'بيتم قبل التصنيع'**
  String get reviewBeforeProduction;

  /// No description provided for @whatComesNext.
  ///
  /// In ar, this message translates to:
  /// **'إيه اللي جاي'**
  String get whatComesNext;

  /// No description provided for @reviewStep1.
  ///
  /// In ar, this message translates to:
  /// **'الخبير بيراجع صورك ومقاساتك وملاحظاتك.'**
  String get reviewStep1;

  /// No description provided for @reviewStep2.
  ///
  /// In ar, this message translates to:
  /// **'لو محتاج توضيح، هيبعتلك سؤال هنا في نفس الشاشة.'**
  String get reviewStep2;

  /// No description provided for @reviewStep3.
  ///
  /// In ar, this message translates to:
  /// **'بعدها بيوصلك عرض السعر ببنود واضحة وإجمالي واحد.'**
  String get reviewStep3;

  /// No description provided for @notifyWhenReviewDone.
  ///
  /// In ar, this message translates to:
  /// **'هيوصلك إشعار أول ما المراجعة تخلص.'**
  String get notifyWhenReviewDone;

  /// No description provided for @reviewDoneNoNotes.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة خلصت من غير ملاحظات'**
  String get reviewDoneNoNotes;

  /// No description provided for @expertReviewedNoChanges.
  ///
  /// In ar, this message translates to:
  /// **'الخبير راجع الطلب ومفيش حاجة محتاجة تعديل.'**
  String get expertReviewedNoChanges;

  /// No description provided for @inspectionDone.
  ///
  /// In ar, this message translates to:
  /// **'تمت المعاينة بنجاح'**
  String get inspectionDone;

  /// No description provided for @dayLabel.
  ///
  /// In ar, this message translates to:
  /// **'يوم {date}'**
  String dayLabel(String date);

  /// No description provided for @nextPhoto.
  ///
  /// In ar, this message translates to:
  /// **'الصورة اللي بعدها'**
  String get nextPhoto;

  /// No description provided for @previousPhoto.
  ///
  /// In ar, this message translates to:
  /// **'الصورة اللي قبلها'**
  String get previousPhoto;

  /// No description provided for @photoOfCount.
  ///
  /// In ar, this message translates to:
  /// **'صورة {index} من {total}'**
  String photoOfCount(String index, String total);

  /// No description provided for @noPhotoComments.
  ///
  /// In ar, this message translates to:
  /// **'مفيش تعليقات على الصور في الأوضة دي.'**
  String get noPhotoComments;

  /// No description provided for @commentsOnThisPhoto.
  ///
  /// In ar, this message translates to:
  /// **'تعليقات على الصورة دي'**
  String get commentsOnThisPhoto;

  /// No description provided for @yourReply.
  ///
  /// In ar, this message translates to:
  /// **'ردك: {reply}'**
  String yourReply(String reply);

  /// No description provided for @repliesReachedExpert.
  ///
  /// In ar, this message translates to:
  /// **'وصلت ردودك للفني'**
  String get repliesReachedExpert;

  /// No description provided for @repliesSentTogether.
  ///
  /// In ar, this message translates to:
  /// **'الردود اللي بتحفظها على الملاحظات بتتبعت للفني كلها مرة واحدة'**
  String get repliesSentTogether;

  /// No description provided for @openChatWithExpert.
  ///
  /// In ar, this message translates to:
  /// **'افتح المحادثة مع الفني'**
  String get openChatWithExpert;

  /// No description provided for @sendMyComment.
  ///
  /// In ar, this message translates to:
  /// **'إرسال تعليقي للفني'**
  String get sendMyComment;

  /// No description provided for @requestQuoteAction.
  ///
  /// In ar, this message translates to:
  /// **'اطلب عرض سعر'**
  String get requestQuoteAction;

  /// No description provided for @editedLabel.
  ///
  /// In ar, this message translates to:
  /// **'تم التعديل'**
  String get editedLabel;

  /// No description provided for @backToOriginalSize.
  ///
  /// In ar, this message translates to:
  /// **'رجعنا للمقاس الأصلي'**
  String get backToOriginalSize;

  /// No description provided for @waitingYourApproval.
  ///
  /// In ar, this message translates to:
  /// **'مستني موافقتك'**
  String get waitingYourApproval;

  /// No description provided for @changeRequested.
  ///
  /// In ar, this message translates to:
  /// **'تغيير مطلوب'**
  String get changeRequested;

  /// No description provided for @willChangeSizeFrom.
  ///
  /// In ar, this message translates to:
  /// **'هنغيّر المقاس من {from} إلى {to}، هيوفّر {saving}'**
  String willChangeSizeFrom(String from, String to, String saving);

  /// No description provided for @noChangeIfRejected.
  ///
  /// In ar, this message translates to:
  /// **'لو مش موافق مش هيتعمل أي تغيير والطلب يفضل زي ما هو.'**
  String get noChangeIfRejected;

  /// No description provided for @agreeToChange.
  ///
  /// In ar, this message translates to:
  /// **'موافق على التعديل'**
  String get agreeToChange;

  /// No description provided for @rejectChange.
  ///
  /// In ar, this message translates to:
  /// **'ارفض التعديل'**
  String get rejectChange;

  /// No description provided for @expertReviewedLine.
  ///
  /// In ar, this message translates to:
  /// **'الخبير راجع {room} ومفيش عليها ملاحظات. مفيش تعديل مطلوب، والطلب زي ما هو.'**
  String expertReviewedLine(String room);

  /// No description provided for @noRoomPhotos.
  ///
  /// In ar, this message translates to:
  /// **'مفيش صور مرفوعة للأوضة دي.'**
  String get noRoomPhotos;

  /// No description provided for @changeSizeFrom.
  ///
  /// In ar, this message translates to:
  /// **'هنغيّر المقاس من '**
  String get changeSizeFrom;

  /// No description provided for @changeSizeTo.
  ///
  /// In ar, this message translates to:
  /// **' لـ '**
  String get changeSizeTo;

  /// No description provided for @changeSizeSaving.
  ///
  /// In ar, this message translates to:
  /// **' — هيوفّر '**
  String get changeSizeSaving;

  /// No description provided for @omranTeam.
  ///
  /// In ar, this message translates to:
  /// **'فريق عمران'**
  String get omranTeam;

  /// No description provided for @expertReviewedYourRequest.
  ///
  /// In ar, this message translates to:
  /// **'خبير في فريق عمران · راجع طلبك'**
  String get expertReviewedYourRequest;

  /// No description provided for @generalRequestNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات عامة على الطلب'**
  String get generalRequestNotes;

  /// No description provided for @wholeRequest.
  ///
  /// In ar, this message translates to:
  /// **'على الطلب كله'**
  String get wholeRequest;

  /// No description provided for @oneNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة واحدة'**
  String get oneNote;

  /// No description provided for @twoNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظتين'**
  String get twoNotes;

  /// No description provided for @notesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} ملاحظة'**
  String notesCount(String count);

  /// No description provided for @roomGenericLabel.
  ///
  /// In ar, this message translates to:
  /// **'أوضة'**
  String get roomGenericLabel;

  /// No description provided for @thisRoom.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة دي'**
  String get thisRoom;

  /// No description provided for @replyAction.
  ///
  /// In ar, this message translates to:
  /// **'رد'**
  String get replyAction;

  /// No description provided for @writeYourReplyToNote.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ردك على الملاحظة دي'**
  String get writeYourReplyToNote;

  /// No description provided for @confirmOk.
  ///
  /// In ar, this message translates to:
  /// **'تمام'**
  String get confirmOk;

  /// No description provided for @stageDone.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get stageDone;

  /// No description provided for @stageCurrent.
  ///
  /// In ar, this message translates to:
  /// **'شغالة دلوقتي'**
  String get stageCurrent;

  /// No description provided for @stageNext.
  ///
  /// In ar, this message translates to:
  /// **'لسه ما بدأتش'**
  String get stageNext;

  /// No description provided for @stageSkipped.
  ///
  /// In ar, this message translates to:
  /// **'اتخطّت'**
  String get stageSkipped;

  /// No description provided for @prodDelivered.
  ///
  /// In ar, this message translates to:
  /// **'اتسلّم'**
  String get prodDelivered;

  /// No description provided for @prodDeliveredOn.
  ///
  /// In ar, this message translates to:
  /// **'اتسلّم في {date}'**
  String prodDeliveredOn(String date);

  /// No description provided for @prodDayOf.
  ///
  /// In ar, this message translates to:
  /// **'يوم {day} من {total}'**
  String prodDayOf(String day, String total);

  /// No description provided for @prodPeriodOver.
  ///
  /// In ar, this message translates to:
  /// **'المدة خلصت، والورشة بكمّلها'**
  String get prodPeriodOver;

  /// No description provided for @prodDaysLeft.
  ///
  /// In ar, this message translates to:
  /// **'فاضل {days} يوم'**
  String prodDaysLeft(String days);

  /// No description provided for @prodExpectedDelivery.
  ///
  /// In ar, this message translates to:
  /// **'التسليم المتوقع {date}'**
  String prodExpectedDelivery(String date);

  /// No description provided for @prodDaysElapsed.
  ///
  /// In ar, this message translates to:
  /// **'{days} يوم'**
  String prodDaysElapsed(String days);

  /// No description provided for @prodNotStarted.
  ///
  /// In ar, this message translates to:
  /// **'لسه ما بدأش'**
  String get prodNotStarted;

  /// No description provided for @prodEngineer.
  ///
  /// In ar, this message translates to:
  /// **'مهندس التنفيذ: {name}'**
  String prodEngineer(String name);

  /// No description provided for @prodEngineerHours.
  ///
  /// In ar, this message translates to:
  /// **'{hours} ساعة'**
  String prodEngineerHours(String hours);

  /// No description provided for @prodStageNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات ورشة {stage}'**
  String prodStageNotes(String stage);

  /// No description provided for @prodDelayReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب التأخير: {reason}'**
  String prodDelayReason(String reason);

  /// No description provided for @prodStartedOn.
  ///
  /// In ar, this message translates to:
  /// **'بدأت {date}'**
  String prodStartedOn(String date);

  /// No description provided for @prodExpectedOn.
  ///
  /// In ar, this message translates to:
  /// **'المتوقع {date}'**
  String prodExpectedOn(String date);

  /// No description provided for @prodNotStartedYet.
  ///
  /// In ar, this message translates to:
  /// **'لم تبدأ بعد'**
  String get prodNotStartedYet;

  /// No description provided for @prodCurrentStage.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة الحالية'**
  String get prodCurrentStage;

  /// No description provided for @prodWorkshopNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة الورشة'**
  String get prodWorkshopNote;

  /// No description provided for @prodProjectStages.
  ///
  /// In ar, this message translates to:
  /// **'مراحل المشروع'**
  String get prodProjectStages;

  /// No description provided for @prodStagePhotos.
  ///
  /// In ar, this message translates to:
  /// **'{count} صورة'**
  String prodStagePhotos(String count);

  /// No description provided for @prodNoStagePhotos.
  ///
  /// In ar, this message translates to:
  /// **'الورشة لسه ما رفعتش صور للمرحلة دي'**
  String get prodNoStagePhotos;

  /// No description provided for @prodOnePhoto.
  ///
  /// In ar, this message translates to:
  /// **'صورة واحدة'**
  String get prodOnePhoto;

  /// No description provided for @prodPhotoOf.
  ///
  /// In ar, this message translates to:
  /// **'{index} من {total}'**
  String prodPhotoOf(String index, String total);

  /// No description provided for @prodSwipe.
  ///
  /// In ar, this message translates to:
  /// **'اسحب'**
  String get prodSwipe;

  /// No description provided for @prodStageDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المرحلة'**
  String get prodStageDetails;

  /// No description provided for @prodStageDetailsOf.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل مرحلة {stage}'**
  String prodStageDetailsOf(String stage);

  /// No description provided for @prodLoadingStage.
  ///
  /// In ar, this message translates to:
  /// **'بنحمّل المرحلة…'**
  String get prodLoadingStage;

  /// No description provided for @prodCannotLoadStage.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل المرحلة'**
  String get prodCannotLoadStage;

  /// No description provided for @prodStageMissing.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة مش موجودة'**
  String get prodStageMissing;

  /// No description provided for @prodStageNotInRequest.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة دي مش جزء من الطلب.'**
  String get prodStageNotInRequest;

  /// No description provided for @prodStartDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ البدء'**
  String get prodStartDate;

  /// No description provided for @prodExpectedDeliveryLabel.
  ///
  /// In ar, this message translates to:
  /// **'التسليم المتوقع'**
  String get prodExpectedDeliveryLabel;

  /// No description provided for @prodNotSetYet.
  ///
  /// In ar, this message translates to:
  /// **'لم يُحدد بعد'**
  String get prodNotSetYet;

  /// No description provided for @prodStageDoneOn.
  ///
  /// In ar, this message translates to:
  /// **'خلصت {date}'**
  String prodStageDoneOn(String date);

  /// No description provided for @stageTitleManufacturing.
  ///
  /// In ar, this message translates to:
  /// **'التصنيع'**
  String get stageTitleManufacturing;

  /// No description provided for @stageTitleFinishing.
  ///
  /// In ar, this message translates to:
  /// **'التشطيب'**
  String get stageTitleFinishing;

  /// No description provided for @stageTitleHandover.
  ///
  /// In ar, this message translates to:
  /// **'التسليم'**
  String get stageTitleHandover;

  /// No description provided for @contractSignNameHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الاسم اللي هيظهر على العقد'**
  String get contractSignNameHint;

  /// No description provided for @contractSignedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم توقيع العقد'**
  String get contractSignedToast;

  /// No description provided for @loadingContract.
  ///
  /// In ar, this message translates to:
  /// **'بنحمّل العقد…'**
  String get loadingContract;

  /// No description provided for @cannotLoadContract.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل العقد'**
  String get cannotLoadContract;

  /// No description provided for @unitsEachHasContract.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه {count} وحدات، لكل وحدة عقدها.'**
  String unitsEachHasContract(String count);

  /// No description provided for @pickUnitForContract.
  ///
  /// In ar, this message translates to:
  /// **'اختار الوحدة عشان تقرا عقدها وتوقّعه.'**
  String get pickUnitForContract;

  /// No description provided for @contractWord.
  ///
  /// In ar, this message translates to:
  /// **'عقد'**
  String get contractWord;

  /// No description provided for @signedWord.
  ///
  /// In ar, this message translates to:
  /// **'موقّع'**
  String get signedWord;

  /// No description provided for @waitingYourSignature.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار توقيعك'**
  String get waitingYourSignature;

  /// No description provided for @allUnits.
  ///
  /// In ar, this message translates to:
  /// **'كل الوحدات'**
  String get allUnits;

  /// No description provided for @contractSignedCopySaved.
  ///
  /// In ar, this message translates to:
  /// **'العقد موقّع. نسخة منه محفوظة في الطلب.'**
  String get contractSignedCopySaved;

  /// No description provided for @signingNow.
  ///
  /// In ar, this message translates to:
  /// **'بنوقّع…'**
  String get signingNow;

  /// No description provided for @confirmSignature.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التوقيع'**
  String get confirmSignature;

  /// No description provided for @signingAgreesToTerms.
  ///
  /// In ar, this message translates to:
  /// **'بالتوقيع إنت موافق على بنود العقد'**
  String get signingAgreesToTerms;

  /// No description provided for @writeNameAsOnContract.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك زي ما تحب يظهر على العقد'**
  String get writeNameAsOnContract;

  /// No description provided for @orderSummary.
  ///
  /// In ar, this message translates to:
  /// **'ملخص الطلب'**
  String get orderSummary;

  /// No description provided for @noItemsYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش بنود متسجلة على الطلب ده. الورشة بتضيف البنود مع عرض السعر، وهتظهر هنا أول ما يتسجل.'**
  String get noItemsYet;

  /// No description provided for @quoteRefLabel.
  ///
  /// In ar, this message translates to:
  /// **'عرض سعر {ref}'**
  String quoteRefLabel(String ref);

  /// No description provided for @paymentsSectionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات'**
  String get paymentsSectionLabel;

  /// No description provided for @expectedDeliveryLabel.
  ///
  /// In ar, this message translates to:
  /// **'التسليم المتوقع'**
  String get expectedDeliveryLabel;

  /// No description provided for @signatureLabel.
  ///
  /// In ar, this message translates to:
  /// **'التوقيع'**
  String get signatureLabel;

  /// No description provided for @afterSigning.
  ///
  /// In ar, this message translates to:
  /// **'بعد التوقيع'**
  String get afterSigning;

  /// No description provided for @contractSignatureTitle.
  ///
  /// In ar, this message translates to:
  /// **'توقيع العقد'**
  String get contractSignatureTitle;

  /// No description provided for @readTheContract.
  ///
  /// In ar, this message translates to:
  /// **'اقرأ العقد'**
  String get readTheContract;

  /// No description provided for @contractNumber.
  ///
  /// In ar, this message translates to:
  /// **'عقد رقم {number}'**
  String contractNumber(String number);

  /// No description provided for @signedState.
  ///
  /// In ar, this message translates to:
  /// **'اتوقّع'**
  String get signedState;

  /// No description provided for @readyToSign.
  ///
  /// In ar, this message translates to:
  /// **'جاهز للتوقيع'**
  String get readyToSign;

  /// No description provided for @workshopParty.
  ///
  /// In ar, this message translates to:
  /// **'الورشة'**
  String get workshopParty;

  /// No description provided for @firstParty.
  ///
  /// In ar, this message translates to:
  /// **'الطرف الأول'**
  String get firstParty;

  /// No description provided for @customerParty.
  ///
  /// In ar, this message translates to:
  /// **'العميل'**
  String get customerParty;

  /// No description provided for @secondParty.
  ///
  /// In ar, this message translates to:
  /// **'الطرف التاني'**
  String get secondParty;

  /// No description provided for @clauseLabel.
  ///
  /// In ar, this message translates to:
  /// **'البند'**
  String get clauseLabel;

  /// No description provided for @quantityLabel.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get quantityLabel;

  /// No description provided for @amountEgpLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ (ج.م)'**
  String get amountEgpLabel;

  /// No description provided for @totalLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get totalLabel;

  /// No description provided for @installmentLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة'**
  String get installmentLabel;

  /// No description provided for @percentLabel.
  ///
  /// In ar, this message translates to:
  /// **'النسبة'**
  String get percentLabel;

  /// No description provided for @stateLabelText.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get stateLabelText;

  /// No description provided for @signHereWithFinger.
  ///
  /// In ar, this message translates to:
  /// **'وقّع هنا بإصبعك'**
  String get signHereWithFinger;

  /// No description provided for @nameOnContract.
  ///
  /// In ar, this message translates to:
  /// **'الاسم اللي هيتكتب على العقد'**
  String get nameOnContract;

  /// No description provided for @clausesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} بند'**
  String clausesCount(String count);

  /// No description provided for @contractTermsTitle.
  ///
  /// In ar, this message translates to:
  /// **'شروط العقد'**
  String get contractTermsTitle;

  /// No description provided for @contractClausesTitle.
  ///
  /// In ar, this message translates to:
  /// **'بنود العقد'**
  String get contractClausesTitle;

  /// No description provided for @clausesRecordedNote.
  ///
  /// In ar, this message translates to:
  /// **'البنود متسجلة في العقد. أي استفسار كلّم الورشة.'**
  String get clausesRecordedNote;

  /// No description provided for @termsGroupPrice.
  ///
  /// In ar, this message translates to:
  /// **'العرض والسعر'**
  String get termsGroupPrice;

  /// No description provided for @termsGroupChanges.
  ///
  /// In ar, this message translates to:
  /// **'التعديلات والدفع'**
  String get termsGroupChanges;

  /// No description provided for @termsGroupDelivery.
  ///
  /// In ar, this message translates to:
  /// **'التنفيذ والتسليم'**
  String get termsGroupDelivery;

  /// No description provided for @termsGroupWarranty.
  ///
  /// In ar, this message translates to:
  /// **'الاستلام والضمان'**
  String get termsGroupWarranty;

  /// No description provided for @termsGroupCancel.
  ///
  /// In ar, this message translates to:
  /// **'الإلغاء والملكية'**
  String get termsGroupCancel;

  /// No description provided for @agreeWord.
  ///
  /// In ar, this message translates to:
  /// **'أوافق'**
  String get agreeWord;

  /// No description provided for @prodDayUnit.
  ///
  /// In ar, this message translates to:
  /// **'يوم'**
  String get prodDayUnit;

  /// No description provided for @prodDaysOutOfTotal.
  ///
  /// In ar, this message translates to:
  /// **'من {total}'**
  String prodDaysOutOfTotal(Object total);

  /// No description provided for @prodContactSupervisor.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع المشرف الفني'**
  String get prodContactSupervisor;

  /// No description provided for @docDaysValue.
  ///
  /// In ar, this message translates to:
  /// **'{days} يوم'**
  String docDaysValue(Object days);

  /// No description provided for @docWarrantyMonths.
  ///
  /// In ar, this message translates to:
  /// **'{months} شهر'**
  String docWarrantyMonths(Object months);

  /// No description provided for @docContractTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي العقد'**
  String get docContractTotal;

  /// No description provided for @docDeposit.
  ///
  /// In ar, this message translates to:
  /// **'المقدم'**
  String get docDeposit;

  /// No description provided for @docRemaining.
  ///
  /// In ar, this message translates to:
  /// **'الباقي'**
  String get docRemaining;

  /// No description provided for @docItemColumn.
  ///
  /// In ar, this message translates to:
  /// **'البند'**
  String get docItemColumn;

  /// No description provided for @docValueColumn.
  ///
  /// In ar, this message translates to:
  /// **'القيمة'**
  String get docValueColumn;

  /// No description provided for @docPartiesSection.
  ///
  /// In ar, this message translates to:
  /// **'طرفا العقد'**
  String get docPartiesSection;

  /// No description provided for @docSubjectSection.
  ///
  /// In ar, this message translates to:
  /// **'موضوع العقد'**
  String get docSubjectSection;

  /// No description provided for @docScopeSection.
  ///
  /// In ar, this message translates to:
  /// **'نطاق الأعمال'**
  String get docScopeSection;

  /// No description provided for @docTermsSection.
  ///
  /// In ar, this message translates to:
  /// **'البنود والشروط'**
  String get docTermsSection;

  /// No description provided for @docMoneySection.
  ///
  /// In ar, this message translates to:
  /// **'المبالغ والسداد'**
  String get docMoneySection;

  /// No description provided for @docContractNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم العقد'**
  String get docContractNumber;

  /// No description provided for @docPartyFirst.
  ///
  /// In ar, this message translates to:
  /// **'الطرف الأول — الورشة'**
  String get docPartyFirst;

  /// No description provided for @docPartySecond.
  ///
  /// In ar, this message translates to:
  /// **'الطرف الثاني — العميل'**
  String get docPartySecond;

  /// No description provided for @docWorkshopPhone.
  ///
  /// In ar, this message translates to:
  /// **'التليفون'**
  String get docWorkshopPhone;

  /// No description provided for @docClientPhone.
  ///
  /// In ar, this message translates to:
  /// **'الهاتف'**
  String get docClientPhone;

  /// No description provided for @docScopeRow.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة / الأعمال'**
  String get docScopeRow;

  /// No description provided for @docExpectedDeliveryDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ التسليم المتوقع'**
  String get docExpectedDeliveryDate;

  /// No description provided for @docReplacement.
  ///
  /// In ar, this message translates to:
  /// **'الاستبدال'**
  String get docReplacement;

  /// No description provided for @docSignedStamp.
  ///
  /// In ar, this message translates to:
  /// **'عقد موقّع'**
  String get docSignedStamp;

  /// No description provided for @docAwaitingSignature.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار التوقيع'**
  String get docAwaitingSignature;

  /// No description provided for @docStateUnderReview.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار التأكيد'**
  String get docStateUnderReview;

  /// No description provided for @docStateCheckPayments.
  ///
  /// In ar, this message translates to:
  /// **'اتأكد من صفحة الدفعات'**
  String get docStateCheckPayments;

  /// No description provided for @docStateLater.
  ///
  /// In ar, this message translates to:
  /// **'لاحقًا'**
  String get docStateLater;

  /// No description provided for @docExecutionContract.
  ///
  /// In ar, this message translates to:
  /// **'عقد تنفيذ'**
  String get docExecutionContract;

  /// No description provided for @docClientSignatureLabel.
  ///
  /// In ar, this message translates to:
  /// **'توقيع العميل'**
  String get docClientSignatureLabel;

  /// No description provided for @openPhotoLabel.
  ///
  /// In ar, this message translates to:
  /// **'افتح الصورة {index}'**
  String openPhotoLabel(Object index);

  /// No description provided for @tapToSignHere.
  ///
  /// In ar, this message translates to:
  /// **'اضغط لتوقّع هنا'**
  String get tapToSignHere;

  /// No description provided for @signatureUsesDeviceDate.
  ///
  /// In ar, this message translates to:
  /// **'التوقيع بيتسجّل بتاريخ الجهاز'**
  String get signatureUsesDeviceDate;

  /// No description provided for @contractSignNameFieldLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم اللي هيظهر على العقد'**
  String get contractSignNameFieldLabel;

  /// No description provided for @prodStagesLoading.
  ///
  /// In ar, this message translates to:
  /// **'بنحمّل مراحل التنفيذ…'**
  String get prodStagesLoading;

  /// No description provided for @prodStagesError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل مراحل الإنتاج'**
  String get prodStagesError;

  /// No description provided for @signErrMultipleContracts.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه أكتر من عقد — اختار الوحدة اللي عايز توقّع عقدها الأول.'**
  String get signErrMultipleContracts;

  /// No description provided for @signErrNoOffer.
  ///
  /// In ar, this message translates to:
  /// **'مفيش عرض سعر معتمد للطلب، فمش قادرين نجهّز العقد.'**
  String get signErrNoOffer;

  /// No description provided for @signErrNoContract.
  ///
  /// In ar, this message translates to:
  /// **'العقد لسه ما اتصدرش للطلب ده.'**
  String get signErrNoContract;

  /// No description provided for @signErrQuoteNotAccepted.
  ///
  /// In ar, this message translates to:
  /// **'لازم تقبل عرض السعر الأول، والعقد بيتوقّع بعدها. ارجع لخطوة العرض واقبله.'**
  String get signErrQuoteNotAccepted;

  /// No description provided for @signErrPaymentsMissing.
  ///
  /// In ar, this message translates to:
  /// **'الطلب ده محتاج تصليح من الفريق قبل التوقيع. كلّمنا من محادثة الطلب.'**
  String get signErrPaymentsMissing;

  /// No description provided for @signErrForbidden.
  ///
  /// In ar, this message translates to:
  /// **'مش مسموح بتوقيع العقد من الحساب ده.'**
  String get signErrForbidden;

  /// No description provided for @signErrOffline.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نوصل للسيرفر. اتأكد من النت وجرّب تاني.'**
  String get signErrOffline;

  /// No description provided for @signErrSessionExpired.
  ///
  /// In ar, this message translates to:
  /// **'الجلسة انتهت. سجّل دخول تاني.'**
  String get signErrSessionExpired;

  /// No description provided for @signErrGeneric.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نوقّع العقد دلوقتي. جرّب تاني، ولو فضلت المشكلة كلّمنا.'**
  String get signErrGeneric;

  /// No description provided for @reviewSaveNote.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الملاحظة'**
  String get reviewSaveNote;

  /// No description provided for @reviewSavedReply.
  ///
  /// In ar, this message translates to:
  /// **'ردك المحفوظ'**
  String get reviewSavedReply;

  /// No description provided for @sysMaintenanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'الورشة تحت الصيانة'**
  String get sysMaintenanceTitle;

  /// No description provided for @sysMaintenanceBody.
  ///
  /// In ar, this message translates to:
  /// **'بنحدّث التطبيق حاليًا. جرّب تاني بعد شوية.'**
  String get sysMaintenanceBody;

  /// No description provided for @sysOpenStore.
  ///
  /// In ar, this message translates to:
  /// **'افتح المتجر وحدّث التطبيق من هناك.'**
  String get sysOpenStore;

  /// No description provided for @sysUpdateTitle.
  ///
  /// In ar, this message translates to:
  /// **'محتاج تحديث'**
  String get sysUpdateTitle;

  /// No description provided for @sysUpdateBody.
  ///
  /// In ar, this message translates to:
  /// **'فيه نسخة أحدث من التطبيق فيها ميزات وتحسينات مهمة. حدّث التطبيق وارجع تاني.'**
  String get sysUpdateBody;

  /// No description provided for @sysUpdateButton.
  ///
  /// In ar, this message translates to:
  /// **'حدّث التطبيق'**
  String get sysUpdateButton;

  /// No description provided for @logoutMessage.
  ///
  /// In ar, this message translates to:
  /// **'هتخرج من حسابك على الجهاز ده. بياناتك وطلباتك هتفضل محفوظة، وتقدر ترجع تسجل دخول في أي وقت.'**
  String get logoutMessage;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In ar, this message translates to:
  /// **'لو أكدت، الحساب هيتقفل ومش هتقدر تسجل دخول تاني بنفس الإيميل.'**
  String get deleteAccountMessage;

  /// No description provided for @callAppFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح تطبيق الاتصال. الرقم: {phone}'**
  String callAppFailed(Object phone);

  /// No description provided for @whatsappUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'واتساب مش متاح على الجهاز. تقدر تتصل بينا أو تنسخ الرقم.'**
  String get whatsappUnavailable;

  /// No description provided for @copyNumber.
  ///
  /// In ar, this message translates to:
  /// **'انسخ الرقم'**
  String get copyNumber;

  /// No description provided for @numberCopied.
  ///
  /// In ar, this message translates to:
  /// **'الرقم اتنسخ'**
  String get numberCopied;

  /// No description provided for @privacyOpenFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح صفحة الخصوصية، جرّب تاني.'**
  String get privacyOpenFailed;

  /// No description provided for @receiptsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الإيصالات'**
  String get receiptsLoadError;

  /// No description provided for @totalPaid.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المدفوع'**
  String get totalPaid;

  /// No description provided for @receiptsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش إيصالات — أول دفعة تتعتمد هيظهر إيصالها هنا.'**
  String get receiptsEmpty;

  /// No description provided for @warrantiesCount.
  ///
  /// In ar, this message translates to:
  /// **'{total} ضمان، {active} سارية'**
  String warrantiesCount(Object active, Object total);

  /// No description provided for @warrantyDaysLeft.
  ///
  /// In ar, this message translates to:
  /// **'فاضل {days} يوم'**
  String warrantyDaysLeft(Object days);

  /// No description provided for @receiptsCountOne.
  ///
  /// In ar, this message translates to:
  /// **'إيصال'**
  String get receiptsCountOne;

  /// No description provided for @receiptsCountMany.
  ///
  /// In ar, this message translates to:
  /// **'إيصالات'**
  String get receiptsCountMany;

  /// No description provided for @levelEconomy.
  ///
  /// In ar, this message translates to:
  /// **'اقتصادي'**
  String get levelEconomy;

  /// No description provided for @levelBalanced.
  ///
  /// In ar, this message translates to:
  /// **'متوازن'**
  String get levelBalanced;

  /// No description provided for @levelPremium.
  ///
  /// In ar, this message translates to:
  /// **'فاخر'**
  String get levelPremium;

  /// No description provided for @levelRecommend.
  ///
  /// In ar, this message translates to:
  /// **'رشّح لي الأنسب'**
  String get levelRecommend;

  /// No description provided for @budgetFrom.
  ///
  /// In ar, this message translates to:
  /// **'من {min}'**
  String budgetFrom(Object min);

  /// No description provided for @budgetUpTo.
  ///
  /// In ar, this message translates to:
  /// **'حتى {max}'**
  String budgetUpTo(Object max);

  /// No description provided for @noQuoteYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش عرض على الطلب ده'**
  String get noQuoteYet;

  /// No description provided for @duePaymentBanner.
  ///
  /// In ar, this message translates to:
  /// **'عليك دفعة مستحقة'**
  String get duePaymentBanner;

  /// No description provided for @duePaymentAction.
  ///
  /// In ar, this message translates to:
  /// **'{amount} · اضغط عشان تدفع'**
  String duePaymentAction(Object amount);

  /// No description provided for @rejectedBanner.
  ///
  /// In ar, this message translates to:
  /// **'الورشة رجّعت الطلب للتعديل. عدّل اللي مطلوب وابعته تاني.'**
  String get rejectedBanner;

  /// No description provided for @rejectedBannerReason.
  ///
  /// In ar, this message translates to:
  /// **'الورشة رجّعت الطلب للتعديل: {reason}'**
  String rejectedBannerReason(Object reason);

  /// No description provided for @editAndResend.
  ///
  /// In ar, this message translates to:
  /// **'عدّل وابعت تاني'**
  String get editAndResend;

  /// No description provided for @requestNumberLine.
  ///
  /// In ar, this message translates to:
  /// **'طلب رقم {number}'**
  String requestNumberLine(Object number);

  /// No description provided for @yourRequestDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل طلبك'**
  String get yourRequestDetails;

  /// No description provided for @stageOrderReceived.
  ///
  /// In ar, this message translates to:
  /// **'استلام الطلب'**
  String get stageOrderReceived;

  /// No description provided for @stageTechnicalReview.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة فنية'**
  String get stageTechnicalReview;

  /// No description provided for @stageContract.
  ///
  /// In ar, this message translates to:
  /// **'العقد'**
  String get stageContract;

  /// No description provided for @stagePayment.
  ///
  /// In ar, this message translates to:
  /// **'الدفع'**
  String get stagePayment;

  /// No description provided for @stageProductionDelivery.
  ///
  /// In ar, this message translates to:
  /// **'التصنيع والتسليم'**
  String get stageProductionDelivery;

  /// No description provided for @tapHere.
  ///
  /// In ar, this message translates to:
  /// **'اضغط هنا'**
  String get tapHere;

  /// No description provided for @stageNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن'**
  String get stageNow;

  /// No description provided for @stageNotStarted.
  ///
  /// In ar, this message translates to:
  /// **'لم يبدأ'**
  String get stageNotStarted;

  /// No description provided for @specMaterials.
  ///
  /// In ar, this message translates to:
  /// **'الخامات'**
  String get specMaterials;

  /// No description provided for @specStorage.
  ///
  /// In ar, this message translates to:
  /// **'التخزين'**
  String get specStorage;

  /// No description provided for @specNeeds.
  ///
  /// In ar, this message translates to:
  /// **'الاحتياجات'**
  String get specNeeds;

  /// No description provided for @specDoors.
  ///
  /// In ar, this message translates to:
  /// **'فتح الأبواب'**
  String get specDoors;

  /// No description provided for @specImportant.
  ///
  /// In ar, this message translates to:
  /// **'المهم بالنسبالك'**
  String get specImportant;

  /// No description provided for @roomDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الأوضة'**
  String get roomDetails;

  /// No description provided for @roomsDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الأوض'**
  String get roomsDetails;

  /// No description provided for @roomTab.
  ///
  /// In ar, this message translates to:
  /// **'أوضة {index}'**
  String roomTab(Object index);

  /// No description provided for @oneRoomFields.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · {count} حقول'**
  String oneRoomFields(Object count);

  /// No description provided for @roomsFieldsCount.
  ///
  /// In ar, this message translates to:
  /// **'{rooms} أوض · {fields} حقل'**
  String roomsFieldsCount(Object fields, Object rooms);

  /// No description provided for @specFieldCm.
  ///
  /// In ar, this message translates to:
  /// **'{label}: {cm} سم'**
  String specFieldCm(Object cm, Object label);

  /// No description provided for @cmValue.
  ///
  /// In ar, this message translates to:
  /// **'{cm} سم'**
  String cmValue(Object cm);

  /// No description provided for @placePhotos.
  ///
  /// In ar, this message translates to:
  /// **'صور المكان'**
  String get placePhotos;

  /// No description provided for @expertNotesOnPhotos.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات الخبير على صورك'**
  String get expertNotesOnPhotos;

  /// No description provided for @photosCountValue.
  ///
  /// In ar, this message translates to:
  /// **'{count} صورة'**
  String photosCountValue(Object count);

  /// No description provided for @photoLimitPlace.
  ///
  /// In ar, this message translates to:
  /// **'الحد {count} صور للمكان'**
  String photoLimitPlace(Object count);

  /// No description provided for @photoLimitRequest.
  ///
  /// In ar, this message translates to:
  /// **'الحد {count} صور للطلب'**
  String photoLimitRequest(Object count);

  /// No description provided for @addedToPlacePhotos.
  ///
  /// In ar, this message translates to:
  /// **'ستضاف إلى صور المكان، وبتوصل للورشة مع طلبك.'**
  String get addedToPlacePhotos;

  /// No description provided for @addedToDesignPhotos.
  ///
  /// In ar, this message translates to:
  /// **'ستضاف إلى صور التصميم.'**
  String get addedToDesignPhotos;

  /// No description provided for @addPhotoTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة الصورة'**
  String get addPhotoTitle;

  /// No description provided for @addPhotosCount.
  ///
  /// In ar, this message translates to:
  /// **'إضافة {count} صور'**
  String addPhotosCount(Object count);

  /// No description provided for @deletePhotoTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الصورة'**
  String get deletePhotoTitle;

  /// No description provided for @deletePhotoMessage.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف الصورة من الطلب نهائيًا.'**
  String get deletePhotoMessage;

  /// No description provided for @deleteAction.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get deleteAction;

  /// No description provided for @uploadPhotosFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نرفع الصور، جرّب تاني.'**
  String get uploadPhotosFailed;

  /// No description provided for @deletePhotoFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نمسح الصورة، جرّب تاني.'**
  String get deletePhotoFailed;

  /// No description provided for @spacePhotoLimit.
  ///
  /// In ar, this message translates to:
  /// **'الحد {count} صور للمكان.'**
  String spacePhotoLimit(Object count);

  /// No description provided for @addPlacePhoto.
  ///
  /// In ar, this message translates to:
  /// **'إضافة صورة المكان'**
  String get addPlacePhoto;

  /// No description provided for @spacePhotosWhy.
  ///
  /// In ar, this message translates to:
  /// **'الصور دي بتوصل للورشة مع طلبك وبتخلي التسعير أدق.'**
  String get spacePhotosWhy;

  /// No description provided for @spacePhotoDeleteMessage.
  ///
  /// In ar, this message translates to:
  /// **'الصورة هتتشال من الطلب نهائيًا.'**
  String get spacePhotoDeleteMessage;

  /// No description provided for @deletePhotoFailedNow.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحذف الصورة دلوقتي.'**
  String get deletePhotoFailedNow;

  /// No description provided for @spacePhotosHint.
  ///
  /// In ar, this message translates to:
  /// **'صورة أو صورتين للمكان بتخلينا نسعّر أدق.'**
  String get spacePhotosHint;

  /// No description provided for @addPhotoAction.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get addPhotoAction;

  /// No description provided for @inspMissedTitle.
  ///
  /// In ar, this message translates to:
  /// **'الميعاد فات'**
  String get inspMissedTitle;

  /// No description provided for @inspWasOn.
  ///
  /// In ar, this message translates to:
  /// **'كان يوم {day}'**
  String inspWasOn(Object day);

  /// No description provided for @inspMissedBody.
  ///
  /// In ar, this message translates to:
  /// **'المعاينة ماتنفذتش في الميعاد ده. اطلب ميعاد جديد ونأكدلك.'**
  String get inspMissedBody;

  /// No description provided for @inspRequestNew.
  ///
  /// In ar, this message translates to:
  /// **'اطلب ميعاد جديد'**
  String get inspRequestNew;

  /// No description provided for @inspProposedTitle.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد مقترح من الورشة'**
  String get inspProposedTitle;

  /// No description provided for @inspProposedLine.
  ///
  /// In ar, this message translates to:
  /// **'المقترح: {when}'**
  String inspProposedLine(Object when);

  /// No description provided for @inspCurrentLine.
  ///
  /// In ar, this message translates to:
  /// **'الحالي: {when}'**
  String inspCurrentLine(Object when);

  /// No description provided for @inspAcceptSlot.
  ///
  /// In ar, this message translates to:
  /// **'أوافق على الميعاد'**
  String get inspAcceptSlot;

  /// No description provided for @inspRejectSlot.
  ///
  /// In ar, this message translates to:
  /// **'أرفض وأقترح ميعاد تاني'**
  String get inspRejectSlot;

  /// No description provided for @inspConfirmedTitle.
  ///
  /// In ar, this message translates to:
  /// **'المعاينة متأكدة'**
  String get inspConfirmedTitle;

  /// No description provided for @inspRequestedTitle.
  ///
  /// In ar, this message translates to:
  /// **'معاينة مطلوبة'**
  String get inspRequestedTitle;

  /// No description provided for @inspOnDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم {day}'**
  String inspOnDay(Object day);

  /// No description provided for @inspEngineerComing.
  ///
  /// In ar, this message translates to:
  /// **'مهندس الورشة هيوصلك في الميعاد ده.'**
  String get inspEngineerComing;

  /// No description provided for @inspAwaitingCompany.
  ///
  /// In ar, this message translates to:
  /// **'في انتظار تأكيد الورشة للميعاد.'**
  String get inspAwaitingCompany;

  /// No description provided for @inspChangeSlot.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الميعاد'**
  String get inspChangeSlot;

  /// No description provided for @inspNeedTitle.
  ///
  /// In ar, this message translates to:
  /// **'محتاجين معاينة قبل السعر النهائي'**
  String get inspNeedTitle;

  /// No description provided for @inspStep1.
  ///
  /// In ar, this message translates to:
  /// **'تحجز يوم المعاينة والعنوان'**
  String get inspStep1;

  /// No description provided for @inspStep2.
  ///
  /// In ar, this message translates to:
  /// **'بنزور المكان ونأكد المقاسات'**
  String get inspStep2;

  /// No description provided for @inspStep3.
  ///
  /// In ar, this message translates to:
  /// **'بنبعت لك السعر النهائي'**
  String get inspStep3;

  /// No description provided for @inspBook.
  ///
  /// In ar, this message translates to:
  /// **'احجز معاينة'**
  String get inspBook;

  /// No description provided for @inspHaveMeasurements.
  ///
  /// In ar, this message translates to:
  /// **'عندي المقاسات الحقيقية'**
  String get inspHaveMeasurements;

  /// No description provided for @inspCtaTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحب نظبط السعر النهائي؟'**
  String get inspCtaTitle;

  /// No description provided for @inspCtaBody.
  ///
  /// In ar, this message translates to:
  /// **'السعر اللي وصلك تقديري. لو حابب، احجز معاينة والمهندس يشوف المكان ويأكد المقاسات.'**
  String get inspCtaBody;

  /// No description provided for @inspChangedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير الميعاد، والورشة هتأكده.'**
  String get inspChangedToast;

  /// No description provided for @inspSentToast.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلب المعاينة، والورشة هتأكد الميعاد.'**
  String get inspSentToast;

  /// No description provided for @inspConfirmedToast.
  ///
  /// In ar, this message translates to:
  /// **'اتأكد الميعاد الجديد.'**
  String get inspConfirmedToast;

  /// No description provided for @inspCancelledToast.
  ///
  /// In ar, this message translates to:
  /// **'اتلغت المعاينة.'**
  String get inspCancelledToast;

  /// No description provided for @inspMeasurementsToast.
  ///
  /// In ar, this message translates to:
  /// **'وصلتنا مقاساتك، والورشة هتسعّر على أساسها.'**
  String get inspMeasurementsToast;

  /// No description provided for @dateNotSet.
  ///
  /// In ar, this message translates to:
  /// **'غير محدد'**
  String get dateNotSet;

  /// No description provided for @inspSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ المقاسات دلوقتي.'**
  String get inspSaveFailed;

  /// No description provided for @inspLockedNote.
  ///
  /// In ar, this message translates to:
  /// **'الميعاد قرب (أقل من ٢٤ ساعة) — كلّمنا في المحادثة والورشة هتعيد الجدولة.'**
  String get inspLockedNote;

  /// No description provided for @inspSheetSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختار اليوم اللي يناسبك، واكتب عنوان المعاينة.'**
  String get inspSheetSubtitle;

  /// No description provided for @inspPickDate.
  ///
  /// In ar, this message translates to:
  /// **'اختار التاريخ'**
  String get inspPickDate;

  /// No description provided for @inspTimeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الوقت'**
  String get inspTimeLabel;

  /// No description provided for @inspCustomTimeNote.
  ///
  /// In ar, this message translates to:
  /// **'لو الميعاد مش من المتاح، اكتب اللي يناسبك وهنأكده معاك.'**
  String get inspCustomTimeNote;

  /// No description provided for @inspAddressLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان المعاينة'**
  String get inspAddressLabel;

  /// No description provided for @inspAddressHint.
  ///
  /// In ar, this message translates to:
  /// **'المدينة، الشارع، رقم العمارة، الدور'**
  String get inspAddressHint;

  /// No description provided for @inspNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة (اختياري)'**
  String get inspNoteLabel;

  /// No description provided for @inspNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: بعد العصر، أو فيلا ورا مسجد'**
  String get inspNoteHint;

  /// No description provided for @inspConfirmBooking.
  ///
  /// In ar, this message translates to:
  /// **'أكد المعاينة'**
  String get inspConfirmBooking;

  /// No description provided for @inspPickDateFirst.
  ///
  /// In ar, this message translates to:
  /// **'اختار التاريخ الأول.'**
  String get inspPickDateFirst;

  /// No description provided for @inspWriteAddressFirst.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوان المعاينة الأول.'**
  String get inspWriteAddressFirst;

  /// No description provided for @inspAnotherSlot.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد تاني'**
  String get inspAnotherSlot;

  /// No description provided for @amSuffix.
  ///
  /// In ar, this message translates to:
  /// **'ص'**
  String get amSuffix;

  /// No description provided for @pmSuffix.
  ///
  /// In ar, this message translates to:
  /// **'م'**
  String get pmSuffix;

  /// No description provided for @inspWallLabel.
  ///
  /// In ar, this message translates to:
  /// **'جدار {n}'**
  String inspWallLabel(Object n);

  /// No description provided for @inspNeedOneMeasure.
  ///
  /// In ar, this message translates to:
  /// **'اكتب مقاس واحد على الأقل.'**
  String get inspNeedOneMeasure;

  /// No description provided for @inspYourMeasurements.
  ///
  /// In ar, this message translates to:
  /// **'مقاساتك الحقيقية'**
  String get inspYourMeasurements;

  /// No description provided for @inspMeasurementsBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المقاسات بالسنتيمتر. ولو المقاسات واضحة مش هنحتاج معاينة.'**
  String get inspMeasurementsBody;

  /// No description provided for @inspWalls.
  ///
  /// In ar, this message translates to:
  /// **'الجدران'**
  String get inspWalls;

  /// No description provided for @inspAddWall.
  ///
  /// In ar, this message translates to:
  /// **'ضيف جدار'**
  String get inspAddWall;

  /// No description provided for @inspNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get inspNotes;

  /// No description provided for @inspNotesHint.
  ///
  /// In ar, this message translates to:
  /// **'أي تفاصيل تفيدنا: فين الباب، فين الشباك، حاجة مش متأكد منها.'**
  String get inspNotesHint;

  /// No description provided for @inspSaveMeasurements.
  ///
  /// In ar, this message translates to:
  /// **'احفظ المقاسات'**
  String get inspSaveMeasurements;

  /// No description provided for @cmUnit.
  ///
  /// In ar, this message translates to:
  /// **'سم'**
  String get cmUnit;

  /// No description provided for @currentOrder.
  ///
  /// In ar, this message translates to:
  /// **'طلبك الحالي'**
  String get currentOrder;

  /// No description provided for @inProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد التنفيذ'**
  String get inProgress;

  /// No description provided for @ratingTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقييم التسليم'**
  String get ratingTitle;

  /// No description provided for @ratingBad.
  ///
  /// In ar, this message translates to:
  /// **'مش عاجبني'**
  String get ratingBad;

  /// No description provided for @ratingFair.
  ///
  /// In ar, this message translates to:
  /// **'مقبول'**
  String get ratingFair;

  /// No description provided for @ratingGood.
  ///
  /// In ar, this message translates to:
  /// **'كويس'**
  String get ratingGood;

  /// No description provided for @ratingVeryGood.
  ///
  /// In ar, this message translates to:
  /// **'حلو جدًا'**
  String get ratingVeryGood;

  /// No description provided for @ratingExcellent.
  ///
  /// In ar, this message translates to:
  /// **'ممتاز'**
  String get ratingExcellent;

  /// No description provided for @ratingSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'مقدرناش نحفظ التقييم — جرّب تاني.'**
  String get ratingSaveFailed;

  /// No description provided for @deliveredTitle.
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك'**
  String get deliveredTitle;

  /// No description provided for @deliveredBody.
  ///
  /// In ar, this message translates to:
  /// **'الورشة سجّلت تسليم طلبك.'**
  String get deliveredBody;

  /// No description provided for @deliveredBodyOn.
  ///
  /// In ar, this message translates to:
  /// **'الورشة سجّلت تسليم طلبك يوم {date}.'**
  String deliveredBodyOn(Object date);

  /// No description provided for @ratingQuestion.
  ///
  /// In ar, this message translates to:
  /// **'إيه رأيك في التجربة؟'**
  String get ratingQuestion;

  /// No description provided for @ratingStarsHint.
  ///
  /// In ar, this message translates to:
  /// **'اختار من نجمة لخمس'**
  String get ratingStarsHint;

  /// No description provided for @ratingNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'تحب تقول حاجة؟ (اختياري)'**
  String get ratingNoteLabel;

  /// No description provided for @ratingNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'إيه اللي عجبك وإيه اللي ممكن يتحسن'**
  String get ratingNoteHint;

  /// No description provided for @ratingLater.
  ///
  /// In ar, this message translates to:
  /// **'بعدين'**
  String get ratingLater;

  /// No description provided for @ratingSubmit.
  ///
  /// In ar, this message translates to:
  /// **'ابعت التقييم'**
  String get ratingSubmit;

  /// No description provided for @quoteVersionTag.
  ///
  /// In ar, this message translates to:
  /// **'v{n}'**
  String quoteVersionTag(Object n);

  /// No description provided for @whatsappInquiryMessage.
  ///
  /// In ar, this message translates to:
  /// **'عايز أستفسر عن طلب'**
  String get whatsappInquiryMessage;

  /// No description provided for @complaintKindLate.
  ///
  /// In ar, this message translates to:
  /// **'الطلب متأخر'**
  String get complaintKindLate;

  /// No description provided for @complaintKindDefect.
  ///
  /// In ar, this message translates to:
  /// **'المنتج فيه عيب'**
  String get complaintKindDefect;

  /// No description provided for @complaintKindSize.
  ///
  /// In ar, this message translates to:
  /// **'المقاسات غلط'**
  String get complaintKindSize;

  /// No description provided for @complaintKindPayment.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في الدفع'**
  String get complaintKindPayment;

  /// No description provided for @complaintKindInstall.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في التركيب'**
  String get complaintKindInstall;

  /// No description provided for @complaintKindMaintenance.
  ///
  /// In ar, this message translates to:
  /// **'صيانة'**
  String get complaintKindMaintenance;

  /// No description provided for @complaintKindOther.
  ///
  /// In ar, this message translates to:
  /// **'حاجة تانية'**
  String get complaintKindOther;

  /// No description provided for @complaintPhotoFailed.
  ///
  /// In ar, this message translates to:
  /// **'الصورة ماترفعتش. {message}'**
  String complaintPhotoFailed(Object message);

  /// No description provided for @complaintOrderNumberHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم الطلب'**
  String get complaintOrderNumberHint;

  /// No description provided for @complaintLinkedToOrder.
  ///
  /// In ar, this message translates to:
  /// **'البلاغ مرتبط بالطلب بتاعك'**
  String get complaintLinkedToOrder;

  /// No description provided for @complaintDescriptionHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اللي حصل بالتفصيل، وإحنا هنتواصل معاك.'**
  String get complaintDescriptionHint;

  /// No description provided for @complaintDescriptionShort.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ١٠ أحرف على الأقل'**
  String get complaintDescriptionShort;

  /// No description provided for @complaintOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوحة'**
  String get complaintOpen;

  /// No description provided for @complaintInProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد المعالجة'**
  String get complaintInProgress;

  /// No description provided for @complaintResolvedConfirm.
  ///
  /// In ar, this message translates to:
  /// **'اتحلّت — مستنية تأكيدك'**
  String get complaintResolvedConfirm;

  /// No description provided for @complaintClosed.
  ///
  /// In ar, this message translates to:
  /// **'مقفولة'**
  String get complaintClosed;

  /// No description provided for @complaintsTitle.
  ///
  /// In ar, this message translates to:
  /// **'شكاويك'**
  String get complaintsTitle;

  /// No description provided for @complaintTeamReply.
  ///
  /// In ar, this message translates to:
  /// **'رد الفريق: {text}'**
  String complaintTeamReply(Object text);

  /// No description provided for @complaintResolvedClose.
  ///
  /// In ar, this message translates to:
  /// **'اتحلّت — أقفل البلاغ'**
  String get complaintResolvedClose;

  /// No description provided for @complaintStillAnIssue.
  ///
  /// In ar, this message translates to:
  /// **'لسه فيه مشكلة'**
  String get complaintStillAnIssue;

  /// No description provided for @complaintPhotosOptional.
  ///
  /// In ar, this message translates to:
  /// **'صور (اختياري)'**
  String get complaintPhotosOptional;

  /// No description provided for @complaintAddPhoto.
  ///
  /// In ar, this message translates to:
  /// **'أضف صورة'**
  String get complaintAddPhoto;

  /// No description provided for @complaintPhotoLimit.
  ///
  /// In ar, this message translates to:
  /// **'تقدر ترفع لحد ٣ صور'**
  String get complaintPhotoLimit;

  /// No description provided for @hintStepRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلبك'**
  String get hintStepRequest;

  /// No description provided for @hintStepQuote.
  ///
  /// In ar, this message translates to:
  /// **'العرض والتعاقد'**
  String get hintStepQuote;

  /// No description provided for @hintStepDelivery.
  ///
  /// In ar, this message translates to:
  /// **'التنفيذ والتسليم'**
  String get hintStepDelivery;

  /// No description provided for @hintChipReceived.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام'**
  String get hintChipReceived;

  /// No description provided for @hintChipQuote.
  ///
  /// In ar, this message translates to:
  /// **'عرض السعر'**
  String get hintChipQuote;

  /// No description provided for @hintChipInProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد التنفيذ'**
  String get hintChipInProgress;

  /// No description provided for @hintTrackOrder.
  ///
  /// In ar, this message translates to:
  /// **'كده هتتابع طلبك'**
  String get hintTrackOrder;

  /// No description provided for @chatGeneralTitle.
  ///
  /// In ar, this message translates to:
  /// **'كلمنا من غير طلب'**
  String get chatGeneralTitle;

  /// No description provided for @chatOrderTitle.
  ///
  /// In ar, this message translates to:
  /// **'محادثة الطلب'**
  String get chatOrderTitle;

  /// No description provided for @chatOrderLine.
  ///
  /// In ar, this message translates to:
  /// **'طلب {number}'**
  String chatOrderLine(Object number);

  /// No description provided for @chatExpertLine.
  ///
  /// In ar, this message translates to:
  /// **'الخبير {name}'**
  String chatExpertLine(Object name);

  /// No description provided for @chatRefresh.
  ///
  /// In ar, this message translates to:
  /// **'حدّث المحادثة'**
  String get chatRefresh;

  /// No description provided for @chatReportProblem.
  ///
  /// In ar, this message translates to:
  /// **'إبلاغ عن مشكلة'**
  String get chatReportProblem;

  /// No description provided for @chatClosedRate.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة اتقفلت — قيّم الخدمة'**
  String get chatClosedRate;

  /// No description provided for @chatRateReply.
  ///
  /// In ar, this message translates to:
  /// **'تقييم الرد'**
  String get chatRateReply;

  /// No description provided for @expertNotesTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات الخبير'**
  String get expertNotesTitle;

  /// No description provided for @expertNotesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحمّل الملاحظات'**
  String get expertNotesLoadError;

  /// No description provided for @expertNoteNumber.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة {n}'**
  String expertNoteNumber(Object n);

  /// No description provided for @expertRoomPhoto.
  ///
  /// In ar, this message translates to:
  /// **'أوضة {room} · صورة {photo}'**
  String expertRoomPhoto(Object photo, Object room);

  /// No description provided for @expertReplyTo.
  ///
  /// In ar, this message translates to:
  /// **'رد على {title}'**
  String expertReplyTo(Object title);

  /// No description provided for @expertReplyHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ردك'**
  String get expertReplyHint;

  /// No description provided for @expertSendReply.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الرد'**
  String get expertSendReply;

  /// No description provided for @expertNotesCount.
  ///
  /// In ar, this message translates to:
  /// **'{n} ملاحظة'**
  String expertNotesCount(Object n);

  /// No description provided for @expertYourReply.
  ///
  /// In ar, this message translates to:
  /// **'ردك: {reply}'**
  String expertYourReply(Object reply);

  /// No description provided for @expertEditReply.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الرد'**
  String get expertEditReply;

  /// No description provided for @expertReply.
  ///
  /// In ar, this message translates to:
  /// **'رد'**
  String get expertReply;

  /// No description provided for @aboutBody.
  ///
  /// In ar, this message translates to:
  /// **'بنصنع أثاث على مقاس بيتك: من أول صورة تبعتهلنا، لمراجعة المقاسات، لعرض السعر، لحد التسليم والتركيب.'**
  String get aboutBody;

  /// No description provided for @companyDetails.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الشركة'**
  String get companyDetails;

  /// No description provided for @contactNumbers.
  ///
  /// In ar, this message translates to:
  /// **'أرقام التواصل'**
  String get contactNumbers;

  /// No description provided for @workingHours.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد العمل'**
  String get workingHours;

  /// No description provided for @theApp.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق'**
  String get theApp;

  /// No description provided for @versionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار'**
  String get versionLabel;

  /// No description provided for @legalSection.
  ///
  /// In ar, this message translates to:
  /// **'قانوني'**
  String get legalSection;

  /// No description provided for @profileNameHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك كامل'**
  String get profileNameHint;

  /// No description provided for @profilePhoneHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم موبايل مصري صحيح (١١ رقم يبدأ بـ ٠١)'**
  String get profilePhoneHint;

  /// No description provided for @profileAddressHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوانك (المنطقة والشارع)'**
  String get profileAddressHint;

  /// No description provided for @completeAccount.
  ///
  /// In ar, this message translates to:
  /// **'كمّل حسابك'**
  String get completeAccount;

  /// No description provided for @toStart.
  ///
  /// In ar, this message translates to:
  /// **'عشان نبدأ'**
  String get toStart;

  /// No description provided for @letsReachYou.
  ///
  /// In ar, this message translates to:
  /// **'خلّينا نعرف نوصل ليك'**
  String get letsReachYou;

  /// No description provided for @profileSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اسمك ورقمك وعنوانك، وبس كده'**
  String get profileSubtitle;

  /// No description provided for @phoneExample.
  ///
  /// In ar, this message translates to:
  /// **'٠١ ٢٣٤ ٥٦ ٧٨ ٩٠'**
  String get phoneExample;

  /// No description provided for @areaStreetHint.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة والشارع'**
  String get areaStreetHint;

  /// No description provided for @saveAndContinue.
  ///
  /// In ar, this message translates to:
  /// **'حفظ ومتابعة'**
  String get saveAndContinue;

  /// No description provided for @inShort.
  ///
  /// In ar, this message translates to:
  /// **'باختصار'**
  String get inShort;

  /// No description provided for @contentsLabel.
  ///
  /// In ar, this message translates to:
  /// **'المحتويات'**
  String get contentsLabel;

  /// No description provided for @roomNotInRequest.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة مش موجودة في الطلب'**
  String get roomNotInRequest;

  /// No description provided for @chatToday.
  ///
  /// In ar, this message translates to:
  /// **'النهاردة'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get chatYesterday;

  /// No description provided for @chatReplyWithin.
  ///
  /// In ar, this message translates to:
  /// **'الرد عادةً في خلال {hours}'**
  String chatReplyWithin(Object hours);

  /// No description provided for @chatHourOne.
  ///
  /// In ar, this message translates to:
  /// **'ساعة'**
  String get chatHourOne;

  /// No description provided for @photoSheetTitle.
  ///
  /// In ar, this message translates to:
  /// **'صور طلبك'**
  String get photoSheetTitle;

  /// No description provided for @photoSheetHint.
  ///
  /// In ar, this message translates to:
  /// **'اسحب لتقلّب · واضغط على الصورة الصغيرة للانتقال'**
  String get photoSheetHint;

  /// No description provided for @photoNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة على الصورة'**
  String get photoNoteLabel;

  /// No description provided for @photoNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اللي عايز الخبير ياخد باله منه في الصورة دي'**
  String get photoNoteHint;

  /// No description provided for @photosAddAction.
  ///
  /// In ar, this message translates to:
  /// **'أضف صور'**
  String get photosAddAction;

  /// No description provided for @photoDeleteAction.
  ///
  /// In ar, this message translates to:
  /// **'احذف الصورة'**
  String get photoDeleteAction;

  /// No description provided for @confirmWord.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirmWord;

  /// No description provided for @sendWord.
  ///
  /// In ar, this message translates to:
  /// **'ابعت'**
  String get sendWord;

  /// No description provided for @proofNoPayment.
  ///
  /// In ar, this message translates to:
  /// **'مفيش دفعة مربوطة بالطلب ده دلوقتي. افتح صفحة دفعات الطلب وشوف المطلوب منك.'**
  String get proofNoPayment;

  /// No description provided for @proofReviewing.
  ///
  /// In ar, this message translates to:
  /// **'بنراجع التحويل وبنأكدلك في أقرب وقت، غالبًا خلال {hours}'**
  String proofReviewing(Object hours);

  /// No description provided for @orderPdfTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب تصميم'**
  String get orderPdfTitle;

  /// No description provided for @orderPdfSection.
  ///
  /// In ar, this message translates to:
  /// **'القسم'**
  String get orderPdfSection;

  /// No description provided for @orderPdfSizes.
  ///
  /// In ar, this message translates to:
  /// **'المقاسات'**
  String get orderPdfSizes;

  /// No description provided for @orderPdfMaterialsSection.
  ///
  /// In ar, this message translates to:
  /// **'الخامات والألوان'**
  String get orderPdfMaterialsSection;

  /// No description provided for @orderPdfMaterials.
  ///
  /// In ar, this message translates to:
  /// **'الخامات'**
  String get orderPdfMaterials;

  /// No description provided for @orderPdfNotSet.
  ///
  /// In ar, this message translates to:
  /// **'مش محدد'**
  String get orderPdfNotSet;

  /// No description provided for @orderPdfNotes.
  ///
  /// In ar, this message translates to:
  /// **'الملاحظات'**
  String get orderPdfNotes;

  /// No description provided for @orderPdfPhotos.
  ///
  /// In ar, this message translates to:
  /// **'صورك'**
  String get orderPdfPhotos;

  /// No description provided for @orderPdfFooter.
  ///
  /// In ar, this message translates to:
  /// **'الورقة دي فيها اللي كتبته واختارته ورفعته. مفيش أسعار هنا — العرض بيطلع بعد المراجعة الفنية.'**
  String get orderPdfFooter;

  /// No description provided for @orderPdfRequestLine.
  ///
  /// In ar, this message translates to:
  /// **'طلب رقم {number}'**
  String orderPdfRequestLine(Object number);

  /// No description provided for @orderPdfSizeValue.
  ///
  /// In ar, this message translates to:
  /// **'{value} سم'**
  String orderPdfSizeValue(Object value);

  /// Receipt signature box on the printed A4 receipt.
  ///
  /// In ar, this message translates to:
  /// **'ختم وتوقيع عمران'**
  String get receiptStampSignature;

  /// Receipt summary column: the amount paid by this receipt.
  ///
  /// In ar, this message translates to:
  /// **'المدفوع بهذا الإيصال'**
  String get receiptPaidWithThis;

  /// Name of a room the customer did not name.
  ///
  /// In ar, this message translates to:
  /// **'أوضة {n}'**
  String shareRoomFallback(int n);

  /// Name for the request when it has no rooms and no section.
  ///
  /// In ar, this message translates to:
  /// **'طلبك'**
  String get shareRequestFallback;

  /// No description provided for @orderPdfWholeOrder.
  ///
  /// In ar, this message translates to:
  /// **'الطلب كله'**
  String get orderPdfWholeOrder;

  /// No description provided for @orderPdfNotAnswered.
  ///
  /// In ar, this message translates to:
  /// **'من غير إجابة'**
  String get orderPdfNotAnswered;

  /// Sub-heading on the request sheet: the answers the customer chose.
  ///
  /// In ar, this message translates to:
  /// **'اختياراتك'**
  String get orderPdfChoices;

  /// Caption under a photo on the request sheet.
  ///
  /// In ar, this message translates to:
  /// **'صورة {n}'**
  String orderPdfPhotoNo(String n);

  /// Place state as it reads on the request sheet.
  ///
  /// In ar, this message translates to:
  /// **'جاهز للقياس'**
  String get sharePlaceReady;

  /// Place state as it reads on the request sheet.
  ///
  /// In ar, this message translates to:
  /// **'لسه بيتشطب'**
  String get sharePlaceFinishing;

  /// Place state as it reads on the request sheet.
  ///
  /// In ar, this message translates to:
  /// **'تحت الإنشاء'**
  String get sharePlaceUnderConstruction;

  /// Place state as it reads on the request sheet.
  ///
  /// In ar, this message translates to:
  /// **'تصميم بس'**
  String get sharePlaceDesignOnly;

  /// No description provided for @authActionHide.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء'**
  String get authActionHide;

  /// No description provided for @authActionShow.
  ///
  /// In ar, this message translates to:
  /// **'إظهار'**
  String get authActionShow;

  /// No description provided for @authChangeEmail.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الإيميل'**
  String get authChangeEmail;

  /// No description provided for @authConfirmButton.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get authConfirmButton;

  /// No description provided for @authConfirmHeadline1.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الكود'**
  String get authConfirmHeadline1;

  /// No description provided for @authConfirmHeadline2.
  ///
  /// In ar, this message translates to:
  /// **'اللي وصلك'**
  String get authConfirmHeadline2;

  /// No description provided for @authConfirmIncomplete.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الكود كاملًا'**
  String get authConfirmIncomplete;

  /// No description provided for @authConfirmPasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة السر تاني'**
  String get authConfirmPasswordHint;

  /// No description provided for @authConfirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة السر'**
  String get authConfirmPasswordLabel;

  /// No description provided for @authDividerOr.
  ///
  /// In ar, this message translates to:
  /// **'أو'**
  String get authDividerOr;

  /// No description provided for @authFieldNameHint.
  ///
  /// In ar, this message translates to:
  /// **'الاسم اللي تحب نناديك بيه'**
  String get authFieldNameHint;

  /// No description provided for @authFieldPasswordHintSignup.
  ///
  /// In ar, this message translates to:
  /// **'٨ أحرف على الأقل'**
  String get authFieldPasswordHintSignup;

  /// No description provided for @authForgotHeadline1.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة السر؟'**
  String get authForgotHeadline1;

  /// No description provided for @authForgotHeadline2.
  ///
  /// In ar, this message translates to:
  /// **'هنرجّعها لك'**
  String get authForgotHeadline2;

  /// No description provided for @authForgotTagline1.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع آمن وسريع'**
  String get authForgotTagline1;

  /// No description provided for @authForgotTagline2.
  ///
  /// In ar, this message translates to:
  /// **'كود التغيير بيوصلك على إيميلك'**
  String get authForgotTagline2;

  /// No description provided for @authLoginLink.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخول'**
  String get authLoginLink;

  /// No description provided for @authNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get authNameLabel;

  /// No description provided for @authNewPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر الجديدة'**
  String get authNewPasswordLabel;

  /// No description provided for @authOpenAppButton.
  ///
  /// In ar, this message translates to:
  /// **'افتح التطبيق'**
  String get authOpenAppButton;

  /// No description provided for @authPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordRule.
  ///
  /// In ar, this message translates to:
  /// **'٨ أحرف على الأقل، وفيها رقم أو رمز'**
  String get authPasswordRule;

  /// No description provided for @authRememberedItLine.
  ///
  /// In ar, this message translates to:
  /// **'افتكرتها؟'**
  String get authRememberedItLine;

  /// No description provided for @authResendNow.
  ///
  /// In ar, this message translates to:
  /// **'ابعت تاني'**
  String get authResendNow;

  /// No description provided for @authResendWaiting.
  ///
  /// In ar, this message translates to:
  /// **'مبعتناش الكود؟ ابعت تاني بعد'**
  String get authResendWaiting;

  /// No description provided for @authResetAfterSaveNote.
  ///
  /// In ar, this message translates to:
  /// **'هترجع تسجل دخول بعد الحفظ'**
  String get authResetAfterSaveNote;

  /// No description provided for @authResetCtaRecover.
  ///
  /// In ar, this message translates to:
  /// **'ابعت رابط جديد'**
  String get authResetCtaRecover;

  /// No description provided for @authResetHeadline1.
  ///
  /// In ar, this message translates to:
  /// **'كلمة سر جديدة'**
  String get authResetHeadline1;

  /// No description provided for @authResetHeadline2.
  ///
  /// In ar, this message translates to:
  /// **'خليها قوية'**
  String get authResetHeadline2;

  /// No description provided for @authResetTitle.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر الجديدة'**
  String get authResetTitle;

  /// No description provided for @authSavePasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'احفظ كلمة السر'**
  String get authSavePasswordButton;

  /// No description provided for @authSendCodeButton.
  ///
  /// In ar, this message translates to:
  /// **'ابعت رابط الاستعادة'**
  String get authSendCodeButton;

  /// No description provided for @authSuccessEmailLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل'**
  String get authSuccessEmailLabel;

  /// No description provided for @authSuccessHeadline1.
  ///
  /// In ar, this message translates to:
  /// **'حسابك اتعمل'**
  String get authSuccessHeadline1;

  /// No description provided for @authSuccessHeadline2.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بيك في عمران'**
  String get authSuccessHeadline2;

  /// No description provided for @authSuccessStateLabel.
  ///
  /// In ar, this message translates to:
  /// **'حالة الحساب'**
  String get authSuccessStateLabel;

  /// No description provided for @authSuccessStateValue.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get authSuccessStateValue;

  /// No description provided for @authTaglineLine1.
  ///
  /// In ar, this message translates to:
  /// **'أثاث بيتعمل على مقاسك'**
  String get authTaglineLine1;

  /// No description provided for @authTaglineLine2.
  ///
  /// In ar, this message translates to:
  /// **'وصنعة تفضل معاك سنين'**
  String get authTaglineLine2;

  /// No description provided for @authTermsAnd.
  ///
  /// In ar, this message translates to:
  /// **'و'**
  String get authTermsAnd;

  /// No description provided for @authTermsPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get authTermsPrivacy;

  /// No description provided for @authTermsTerms.
  ///
  /// In ar, this message translates to:
  /// **'شروط الاستخدام'**
  String get authTermsTerms;

  /// No description provided for @authVConfirmEmpty.
  ///
  /// In ar, this message translates to:
  /// **'أكّد كلمة السر'**
  String get authVConfirmEmpty;

  /// No description provided for @authVEmailEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب إيميلك'**
  String get authVEmailEmpty;

  /// No description provided for @authVEmailInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل مش مظبوط — اتأكد من الصيغة.'**
  String get authVEmailInvalid;

  /// No description provided for @authVNameEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك'**
  String get authVNameEmpty;

  /// No description provided for @authVNameShort.
  ///
  /// In ar, this message translates to:
  /// **'الاسم قصير جدًا'**
  String get authVNameShort;

  /// No description provided for @authVPasswordChoose.
  ///
  /// In ar, this message translates to:
  /// **'اختار كلمة السر'**
  String get authVPasswordChoose;

  /// No description provided for @authVPasswordEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة السر'**
  String get authVPasswordEmpty;

  /// No description provided for @authVPasswordShort.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر لازم ٨ أحرف على الأقل'**
  String get authVPasswordShort;

  /// No description provided for @authVPasswordWeak.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر لازم ٨ أحرف على الأقل، وفيها رقم أو رمز'**
  String get authVPasswordWeak;

  /// No description provided for @authVPasswordsDiffer.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السرين مش زي بعض'**
  String get authVPasswordsDiffer;

  /// No description provided for @authEBadCredentials.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الدخول مش صحيحة. راجع الإيميل وكلمة السر'**
  String get authEBadCredentials;

  /// No description provided for @authEEmailNotConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل ده لسه مش متأكد منه. بعتنالك كود جديد'**
  String get authEEmailNotConfirmed;

  /// No description provided for @authERateLimit.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كتير. استنى شوية وجرّب تاني'**
  String get authERateLimit;

  /// No description provided for @authEOffline.
  ///
  /// In ar, this message translates to:
  /// **'مفيش اتصال بالإنترنت. جرّب تاني'**
  String get authEOffline;

  /// No description provided for @authEUnknown.
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة. جرّب تاني'**
  String get authEUnknown;

  /// No description provided for @authEEmailRegistered.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل ده مسجل قبل كده. سجّل دخول'**
  String get authEEmailRegistered;

  /// No description provided for @authEWeakPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر ضعيفة. جرّب كلمة سر أقوى'**
  String get authEWeakPassword;

  /// No description provided for @authEForgotSentOn.
  ///
  /// In ar, this message translates to:
  /// **'بعتنالك رابط على'**
  String get authEForgotSentOn;

  /// No description provided for @authENoSuchEmail.
  ///
  /// In ar, this message translates to:
  /// **'مفيش إيميل بالعنوان ده'**
  String get authENoSuchEmail;

  /// No description provided for @authESendLater.
  ///
  /// In ar, this message translates to:
  /// **'استنى شوية قبل ما تبعت تاني'**
  String get authESendLater;

  /// No description provided for @authESendFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نبعت الإيميل دلوقتي. جرّب تاني'**
  String get authESendFailed;

  /// No description provided for @authEWrongCode.
  ///
  /// In ar, this message translates to:
  /// **'الكود غلط. جرّب تاني'**
  String get authEWrongCode;

  /// No description provided for @authECodeExpired.
  ///
  /// In ar, this message translates to:
  /// **'الكود انتهت صلاحيته. اطلب كود جديد'**
  String get authECodeExpired;

  /// No description provided for @authETooManyOtp.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كتير. استنى دقيقة وجرّب تاني'**
  String get authETooManyOtp;

  /// No description provided for @authELinkExpired.
  ///
  /// In ar, this message translates to:
  /// **'الرابط انتهت صلاحيته. اطلب رابط جديد'**
  String get authELinkExpired;

  /// No description provided for @authEPasswordRejected.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر مرفوضة. جرّب كلمة سر تانية'**
  String get authEPasswordRejected;

  /// No description provided for @authESamePassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر الجديدة لازم تختلف عن القديمة'**
  String get authESamePassword;

  /// No description provided for @authESessionEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت الجلسة. سجّل دخول تاني'**
  String get authESessionEnded;

  /// No description provided for @authEProviderOff.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول بجوجل مش متاح دلوقتي. استخدم بريدك وكلمة السر'**
  String get authEProviderOff;

  /// No description provided for @inspectionRescheduledToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير الميعاد، والورشة هتأكده.'**
  String get inspectionRescheduledToast;

  /// No description provided for @inspectionRequestedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلب المعاينة، والورشة هتأكد الميعاد.'**
  String get inspectionRequestedToast;

  /// No description provided for @inspectionTimeConfirmedToast.
  ///
  /// In ar, this message translates to:
  /// **'اتأكد الميعاد الجديد.'**
  String get inspectionTimeConfirmedToast;

  /// No description provided for @inspectionMeasuresReceivedToast.
  ///
  /// In ar, this message translates to:
  /// **'وصلتنا مقاساتك، والورشة هتسعّر على أساسها.'**
  String get inspectionMeasuresReceivedToast;

  /// No description provided for @inspectionMeasuresSaveFailedToast.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نحفظ المقاسات دلوقتي.'**
  String get inspectionMeasuresSaveFailedToast;

  /// No description provided for @chatRatingAlreadyRecorded.
  ///
  /// In ar, this message translates to:
  /// **'التقييم اتسجل قبل كده'**
  String get chatRatingAlreadyRecorded;

  /// No description provided for @chatRatingSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نسجل التقييم، جرّب تاني.'**
  String get chatRatingSaveFailed;

  /// No description provided for @chatEmptyGeneral.
  ///
  /// In ar, this message translates to:
  /// **'ابعت سؤالك وهنرد عليك من الفريق.'**
  String get chatEmptyGeneral;

  /// No description provided for @chatEmptyExpert.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الكلام مع الخبير المسؤول عن طلبك.'**
  String get chatEmptyExpert;

  /// No description provided for @paymentProofOpenFailed.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح صورة الإثبات دلوقتي، جرّب تاني.'**
  String get paymentProofOpenFailed;

  /// No description provided for @paymentProofUploadAgain.
  ///
  /// In ar, this message translates to:
  /// **'ارفع إثبات تاني'**
  String get paymentProofUploadAgain;

  /// No description provided for @paymentProofUpload.
  ///
  /// In ar, this message translates to:
  /// **'ارفع إثبات الدفع'**
  String get paymentProofUpload;

  /// No description provided for @paymentProofNoReferenceYet.
  ///
  /// In ar, this message translates to:
  /// **'الإثبات مرفوع، والرقم لسه ما اتسجلش'**
  String get paymentProofNoReferenceYet;

  /// No description provided for @transferNoAmountDue.
  ///
  /// In ar, this message translates to:
  /// **'مفيش مبلغ مطلوب على الطلب ده دلوقتي. أي دفعة جديدة هتظهر في صفحة دفعات الطلب.'**
  String get transferNoAmountDue;

  /// No description provided for @sheetNotSpecified.
  ///
  /// In ar, this message translates to:
  /// **'لم يحددها'**
  String get sheetNotSpecified;

  /// No description provided for @sheetYourNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظتك'**
  String get sheetYourNote;

  /// No description provided for @sheetClose.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get sheetClose;

  /// No description provided for @measurementsCountZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش مقاسات'**
  String measurementsCountZero(String count);

  /// No description provided for @measurementsCountOne.
  ///
  /// In ar, this message translates to:
  /// **'مقاس واحد'**
  String get measurementsCountOne;

  /// No description provided for @measurementsCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'مقاسان'**
  String measurementsCountTwo(String count);

  /// No description provided for @measurementsCountFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} مقاسات'**
  String measurementsCountFew(String count);

  /// No description provided for @measurementsCountMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} مقاسًا'**
  String measurementsCountMany(String count);

  /// No description provided for @measurementsCountRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} مقاس'**
  String measurementsCountRest(String count);

  /// No description provided for @itemsCountZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش بنود'**
  String itemsCountZero(String count);

  /// No description provided for @itemsCountOne.
  ///
  /// In ar, this message translates to:
  /// **'بند واحد'**
  String get itemsCountOne;

  /// No description provided for @itemsCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'بندان'**
  String itemsCountTwo(String count);

  /// No description provided for @itemsCountFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} بنود'**
  String itemsCountFew(String count);

  /// No description provided for @itemsCountMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} بندًا'**
  String itemsCountMany(String count);

  /// No description provided for @itemsCountRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} بند'**
  String itemsCountRest(String count);

  /// No description provided for @notesCountZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ملاحظات'**
  String notesCountZero(String count);

  /// No description provided for @notesCountOne.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة واحدة'**
  String get notesCountOne;

  /// No description provided for @notesCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظتان'**
  String notesCountTwo(String count);

  /// No description provided for @notesCountFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} ملاحظات'**
  String notesCountFew(String count);

  /// No description provided for @notesCountMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} ملاحظة'**
  String notesCountMany(String count);

  /// No description provided for @notesCountRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} ملاحظة'**
  String notesCountRest(String count);

  /// No description provided for @expertNotesCountZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ملاحظات'**
  String expertNotesCountZero(String n);

  /// No description provided for @expertNotesCountOne.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة واحدة'**
  String get expertNotesCountOne;

  /// No description provided for @expertNotesCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظتان'**
  String expertNotesCountTwo(String n);

  /// No description provided for @expertNotesCountFew.
  ///
  /// In ar, this message translates to:
  /// **'{n} ملاحظات'**
  String expertNotesCountFew(String n);

  /// No description provided for @expertNotesCountMany.
  ///
  /// In ar, this message translates to:
  /// **'{n} ملاحظة'**
  String expertNotesCountMany(String n);

  /// No description provided for @expertNotesCountRest.
  ///
  /// In ar, this message translates to:
  /// **'{n} ملاحظة'**
  String expertNotesCountRest(String n);

  /// No description provided for @prodStagePhotosZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش صور'**
  String prodStagePhotosZero(String count);

  /// No description provided for @prodStagePhotosOne.
  ///
  /// In ar, this message translates to:
  /// **'صورة واحدة'**
  String get prodStagePhotosOne;

  /// No description provided for @prodStagePhotosTwo.
  ///
  /// In ar, this message translates to:
  /// **'صورتان'**
  String prodStagePhotosTwo(String count);

  /// No description provided for @prodStagePhotosFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} صور'**
  String prodStagePhotosFew(String count);

  /// No description provided for @prodStagePhotosMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} صورة'**
  String prodStagePhotosMany(String count);

  /// No description provided for @prodStagePhotosRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} صورة'**
  String prodStagePhotosRest(String count);

  /// No description provided for @photosCountValueZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش صور'**
  String photosCountValueZero(String count);

  /// No description provided for @photosCountValueOne.
  ///
  /// In ar, this message translates to:
  /// **'صورة واحدة'**
  String get photosCountValueOne;

  /// No description provided for @photosCountValueTwo.
  ///
  /// In ar, this message translates to:
  /// **'صورتان'**
  String photosCountValueTwo(String count);

  /// No description provided for @photosCountValueFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} صور'**
  String photosCountValueFew(String count);

  /// No description provided for @photosCountValueMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} صورة'**
  String photosCountValueMany(String count);

  /// No description provided for @photosCountValueRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} صورة'**
  String photosCountValueRest(String count);

  /// No description provided for @addPhotosCountOne.
  ///
  /// In ar, this message translates to:
  /// **'إضافة صورة واحدة'**
  String get addPhotosCountOne;

  /// No description provided for @addPhotosCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'إضافة صورتين'**
  String addPhotosCountTwo(String count);

  /// No description provided for @addPhotosCountFew.
  ///
  /// In ar, this message translates to:
  /// **'إضافة {count} صور'**
  String addPhotosCountFew(String count);

  /// No description provided for @addPhotosCountMany.
  ///
  /// In ar, this message translates to:
  /// **'إضافة {count} صورة'**
  String addPhotosCountMany(String count);

  /// No description provided for @addPhotosCountRest.
  ///
  /// In ar, this message translates to:
  /// **'إضافة {count} صورة'**
  String addPhotosCountRest(String count);

  /// No description provided for @photoLimitPlaceOne.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بصورة واحدة للمكان'**
  String get photoLimitPlaceOne;

  /// No description provided for @photoLimitPlaceTwo.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بصورتين للمكان'**
  String photoLimitPlaceTwo(String count);

  /// No description provided for @photoLimitPlaceFew.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صور للمكان'**
  String photoLimitPlaceFew(String count);

  /// No description provided for @photoLimitPlaceMany.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صورة للمكان'**
  String photoLimitPlaceMany(String count);

  /// No description provided for @photoLimitPlaceRest.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صورة للمكان'**
  String photoLimitPlaceRest(String count);

  /// No description provided for @spacePhotoLimitOne.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بصورة واحدة للمكان.'**
  String get spacePhotoLimitOne;

  /// No description provided for @spacePhotoLimitTwo.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بصورتين للمكان.'**
  String spacePhotoLimitTwo(String count);

  /// No description provided for @spacePhotoLimitFew.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صور للمكان.'**
  String spacePhotoLimitFew(String count);

  /// No description provided for @spacePhotoLimitMany.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صورة للمكان.'**
  String spacePhotoLimitMany(String count);

  /// No description provided for @spacePhotoLimitRest.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صورة للمكان.'**
  String spacePhotoLimitRest(String count);

  /// No description provided for @photoLimitRequestOne.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بصورة واحدة للطلب'**
  String get photoLimitRequestOne;

  /// No description provided for @photoLimitRequestTwo.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بصورتين للطلب'**
  String photoLimitRequestTwo(String count);

  /// No description provided for @photoLimitRequestFew.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صور للطلب'**
  String photoLimitRequestFew(String count);

  /// No description provided for @photoLimitRequestMany.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صورة للطلب'**
  String photoLimitRequestMany(String count);

  /// No description provided for @photoLimitRequestRest.
  ///
  /// In ar, this message translates to:
  /// **'مسموح بـ{count} صورة للطلب'**
  String photoLimitRequestRest(String count);

  /// No description provided for @piecesLabelZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش قطع'**
  String piecesLabelZero(String count);

  /// No description provided for @piecesLabelOne.
  ///
  /// In ar, this message translates to:
  /// **'قطعة واحدة'**
  String get piecesLabelOne;

  /// No description provided for @piecesLabelTwo.
  ///
  /// In ar, this message translates to:
  /// **'قطعتان'**
  String piecesLabelTwo(String count);

  /// No description provided for @piecesLabelFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطع'**
  String piecesLabelFew(String count);

  /// No description provided for @piecesLabelMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطعة'**
  String piecesLabelMany(String count);

  /// No description provided for @piecesLabelRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطعة'**
  String piecesLabelRest(String count);

  /// No description provided for @pieceLabelZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش قطع'**
  String pieceLabelZero(String count);

  /// No description provided for @pieceLabelOne.
  ///
  /// In ar, this message translates to:
  /// **'قطعة واحدة'**
  String pieceLabelOne(String count);

  /// No description provided for @pieceLabelTwo.
  ///
  /// In ar, this message translates to:
  /// **'قطعتان'**
  String pieceLabelTwo(String count);

  /// No description provided for @pieceLabelFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطع'**
  String pieceLabelFew(String count);

  /// No description provided for @pieceLabelMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطعة'**
  String pieceLabelMany(String count);

  /// No description provided for @pieceLabelRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} قطعة'**
  String pieceLabelRest(String count);

  /// No description provided for @clausesCountZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش بنود'**
  String clausesCountZero(String count);

  /// No description provided for @clausesCountOne.
  ///
  /// In ar, this message translates to:
  /// **'بند واحد'**
  String get clausesCountOne;

  /// No description provided for @clausesCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'بندان'**
  String clausesCountTwo(String count);

  /// No description provided for @clausesCountFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} بنود'**
  String clausesCountFew(String count);

  /// No description provided for @clausesCountMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} بندًا'**
  String clausesCountMany(String count);

  /// No description provided for @clausesCountRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} بند'**
  String clausesCountRest(String count);

  /// No description provided for @warrantiesCountZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ضمانات'**
  String warrantiesCountZero(String active, String total);

  /// No description provided for @warrantiesCountOne.
  ///
  /// In ar, this message translates to:
  /// **'ضمان واحد، {active} ساري'**
  String warrantiesCountOne(String active);

  /// No description provided for @warrantiesCountTwo.
  ///
  /// In ar, this message translates to:
  /// **'ضمانان، {active} ساري'**
  String warrantiesCountTwo(String active, String total);

  /// No description provided for @warrantiesCountFew.
  ///
  /// In ar, this message translates to:
  /// **'{total} ضمانات، {active} ساري'**
  String warrantiesCountFew(String active, String total);

  /// No description provided for @warrantiesCountMany.
  ///
  /// In ar, this message translates to:
  /// **'{total} ضمانًا، {active} ساري'**
  String warrantiesCountMany(String active, String total);

  /// No description provided for @warrantiesCountRest.
  ///
  /// In ar, this message translates to:
  /// **'{total} ضمان، {active} ساري'**
  String warrantiesCountRest(String active, String total);

  /// No description provided for @quoteCountLabelZero.
  ///
  /// In ar, this message translates to:
  /// **'مفيش عروض'**
  String quoteCountLabelZero(String count);

  /// No description provided for @quoteCountLabelOne.
  ///
  /// In ar, this message translates to:
  /// **'عرض واحد'**
  String get quoteCountLabelOne;

  /// No description provided for @quoteCountLabelTwo.
  ///
  /// In ar, this message translates to:
  /// **'عرضان'**
  String quoteCountLabelTwo(String count);

  /// No description provided for @quoteCountLabelFew.
  ///
  /// In ar, this message translates to:
  /// **'{count} عروض'**
  String quoteCountLabelFew(String count);

  /// No description provided for @quoteCountLabelMany.
  ///
  /// In ar, this message translates to:
  /// **'{count} عرضًا'**
  String quoteCountLabelMany(String count);

  /// No description provided for @quoteCountLabelRest.
  ///
  /// In ar, this message translates to:
  /// **'{count} عرض'**
  String quoteCountLabelRest(String count);

  /// No description provided for @quoteSeveralHintOne.
  ///
  /// In ar, this message translates to:
  /// **'فيه عرض واحد لك — ده العرض رقم {index}'**
  String quoteSeveralHintOne(String index);

  /// No description provided for @quoteSeveralHintTwo.
  ///
  /// In ar, this message translates to:
  /// **'فيه عرضان لك — ده العرض رقم {index}'**
  String quoteSeveralHintTwo(String count, String index);

  /// No description provided for @quoteSeveralHintFew.
  ///
  /// In ar, this message translates to:
  /// **'فيه {count} عروض لك — ده العرض رقم {index}'**
  String quoteSeveralHintFew(String count, String index);

  /// No description provided for @quoteSeveralHintMany.
  ///
  /// In ar, this message translates to:
  /// **'فيه {count} عرضًا لك — ده العرض رقم {index}'**
  String quoteSeveralHintMany(String count, String index);

  /// No description provided for @quoteSeveralHintRest.
  ///
  /// In ar, this message translates to:
  /// **'فيه {count} عرض لك — ده العرض رقم {index}'**
  String quoteSeveralHintRest(String count, String index);

  /// No description provided for @unitsEachHasContractOne.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه وحدة واحدة، لكل وحدة عقدها.'**
  String get unitsEachHasContractOne;

  /// No description provided for @unitsEachHasContractTwo.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه وحدتان، لكل وحدة عقدها.'**
  String unitsEachHasContractTwo(String count);

  /// No description provided for @unitsEachHasContractFew.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه {count} وحدات، لكل وحدة عقدها.'**
  String unitsEachHasContractFew(String count);

  /// No description provided for @unitsEachHasContractMany.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه {count} وحدة، لكل وحدة عقدها.'**
  String unitsEachHasContractMany(String count);

  /// No description provided for @unitsEachHasContractRest.
  ///
  /// In ar, this message translates to:
  /// **'الطلب فيه {count} وحدة، لكل وحدة عقدها.'**
  String unitsEachHasContractRest(String count);

  /// No description provided for @minutesAgoZero.
  ///
  /// In ar, this message translates to:
  /// **'من شوية'**
  String get minutesAgoZero;

  /// No description provided for @minutesAgoOne.
  ///
  /// In ar, this message translates to:
  /// **'من دقيقة'**
  String get minutesAgoOne;

  /// No description provided for @minutesAgoTwo.
  ///
  /// In ar, this message translates to:
  /// **'من دقيقتين'**
  String get minutesAgoTwo;

  /// No description provided for @minutesAgoFew.
  ///
  /// In ar, this message translates to:
  /// **'من {count} دقايق'**
  String minutesAgoFew(String count);

  /// No description provided for @minutesAgoMany.
  ///
  /// In ar, this message translates to:
  /// **'من {count} دقيقة'**
  String minutesAgoMany(String count);

  /// No description provided for @minutesAgoRest.
  ///
  /// In ar, this message translates to:
  /// **'من {count} دقيقة'**
  String minutesAgoRest(String count);

  /// No description provided for @oneRoomFieldsZero.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · مفيش حقول'**
  String get oneRoomFieldsZero;

  /// No description provided for @oneRoomFieldsOne.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · حقل واحد'**
  String get oneRoomFieldsOne;

  /// No description provided for @oneRoomFieldsTwo.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · حقلان'**
  String oneRoomFieldsTwo(String count);

  /// No description provided for @oneRoomFieldsFew.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · {count} حقول'**
  String oneRoomFieldsFew(String count);

  /// No description provided for @oneRoomFieldsMany.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · {count} حقلًا'**
  String oneRoomFieldsMany(String count);

  /// No description provided for @oneRoomFieldsRest.
  ///
  /// In ar, this message translates to:
  /// **'أوضة واحدة · {count} حقل'**
  String oneRoomFieldsRest(String count);

  /// No description provided for @firstOfThreeOne.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى من دفعة واحدة · الإجمالي {total}'**
  String firstOfThreeOne(String total);

  /// No description provided for @firstOfThreeTwo.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى من دفعتين · الإجمالي {total}'**
  String firstOfThreeTwo(String count, String total);

  /// No description provided for @firstOfThreeFew.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى من {count} دفعات · الإجمالي {total}'**
  String firstOfThreeFew(String count, String total);

  /// No description provided for @firstOfThreeMany.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى من {count} دفعة · الإجمالي {total}'**
  String firstOfThreeMany(String count, String total);

  /// No description provided for @firstOfThreeRest.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة الأولى من {count} دفعة · الإجمالي {total}'**
  String firstOfThreeRest(String count, String total);

  /// No description provided for @languageSwitchLabel.
  ///
  /// In ar, this message translates to:
  /// **'تغيير اللغة'**
  String get languageSwitchLabel;

  /// No description provided for @paymentRemaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي من {kind}: {amount}'**
  String paymentRemaining(String kind, String amount);

  /// No description provided for @stepFinishMaterials.
  ///
  /// In ar, this message translates to:
  /// **'الطراز والخامات'**
  String get stepFinishMaterials;

  /// No description provided for @stepNotesAndTiming.
  ///
  /// In ar, this message translates to:
  /// **'الملاحظات وميعاد الشغل'**
  String get stepNotesAndTiming;

  /// No description provided for @photosAndPlaceTitle.
  ///
  /// In ar, this message translates to:
  /// **'صور {room} والمكان'**
  String photosAndPlaceTitle(Object room);

  /// No description provided for @upToEightPhotos.
  ///
  /// In ar, this message translates to:
  /// **'لحد ٨ صور'**
  String get upToEightPhotos;

  /// No description provided for @onePhotoBadge.
  ///
  /// In ar, this message translates to:
  /// **'صورة واحدة'**
  String get onePhotoBadge;

  /// No description provided for @continueToRoomQuestions.
  ///
  /// In ar, this message translates to:
  /// **'كمّل لأسئلة {room}'**
  String continueToRoomQuestions(Object room);

  /// No description provided for @usagePageMessage.
  ///
  /// In ar, this message translates to:
  /// **'اختار اللي عندك بالفعل.'**
  String get usagePageMessage;

  /// No description provided for @questionWorkType.
  ///
  /// In ar, this message translates to:
  /// **'نوع الشغل'**
  String get questionWorkType;

  /// No description provided for @questionLook.
  ///
  /// In ar, this message translates to:
  /// **'شكل الخامة'**
  String get questionLook;

  /// No description provided for @questionGloss.
  ///
  /// In ar, this message translates to:
  /// **'اللمعة'**
  String get questionGloss;

  /// No description provided for @questionTopCabinets.
  ///
  /// In ar, this message translates to:
  /// **'الدولاب العلوي'**
  String get questionTopCabinets;

  /// No description provided for @questionCountertop.
  ///
  /// In ar, this message translates to:
  /// **'الرخامة'**
  String get questionCountertop;

  /// No description provided for @questionAppliancesExist.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة موجودة ولا لسه؟'**
  String get questionAppliancesExist;

  /// No description provided for @countertopNotPriced.
  ///
  /// In ar, this message translates to:
  /// **'مش داخل التسعير حاليًا'**
  String get countertopNotPriced;

  /// No description provided for @shapeOneWall.
  ///
  /// In ar, this message translates to:
  /// **'جدار واحد'**
  String get shapeOneWall;

  /// No description provided for @shapeL.
  ///
  /// In ar, this message translates to:
  /// **'حرف L'**
  String get shapeL;

  /// No description provided for @shapeU.
  ///
  /// In ar, this message translates to:
  /// **'حرف U'**
  String get shapeU;

  /// No description provided for @wallsSection.
  ///
  /// In ar, this message translates to:
  /// **'أطوال الجدران'**
  String get wallsSection;

  /// No description provided for @wallOne.
  ///
  /// In ar, this message translates to:
  /// **'طول الجدار'**
  String get wallOne;

  /// No description provided for @wallTwo.
  ///
  /// In ar, this message translates to:
  /// **'الجدار التاني'**
  String get wallTwo;

  /// No description provided for @wallThree.
  ///
  /// In ar, this message translates to:
  /// **'الجدار التالت'**
  String get wallThree;

  /// No description provided for @heightAndDepth.
  ///
  /// In ar, this message translates to:
  /// **'الارتفاع والعمق'**
  String get heightAndDepth;

  /// No description provided for @optionalBadge.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get optionalBadge;

  /// No description provided for @measurementsSourceQuestion.
  ///
  /// In ar, this message translates to:
  /// **'مصدر المقاسات'**
  String get measurementsSourceQuestion;

  /// No description provided for @notesPageMessage.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اللي مش باين في الصور.'**
  String get notesPageMessage;

  /// No description provided for @finishTimeQuestion.
  ///
  /// In ar, this message translates to:
  /// **'محتاج الشغل إمتى؟'**
  String get finishTimeQuestion;

  /// No description provided for @finishTimeWithinMonth.
  ///
  /// In ar, this message translates to:
  /// **'خلال شهر'**
  String get finishTimeWithinMonth;

  /// No description provided for @finishTimeOneToThree.
  ///
  /// In ar, this message translates to:
  /// **'من شهر لـ٣ شهور'**
  String get finishTimeOneToThree;

  /// No description provided for @finishTimeMoreThanThree.
  ///
  /// In ar, this message translates to:
  /// **'أكتر من ٣ شهور'**
  String get finishTimeMoreThanThree;

  /// No description provided for @finishTimeUndecided.
  ///
  /// In ar, this message translates to:
  /// **'مش محدد'**
  String get finishTimeUndecided;

  /// No description provided for @finishTimeHint.
  ///
  /// In ar, this message translates to:
  /// **'ده مش ميعاد بدء التنفيذ.'**
  String get finishTimeHint;

  /// No description provided for @roomSectionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة'**
  String get roomSectionLabel;

  /// No description provided for @sizesSectionLabel.
  ///
  /// In ar, this message translates to:
  /// **'المقاسات'**
  String get sizesSectionLabel;

  /// No description provided for @answersSectionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإجابات'**
  String get answersSectionLabel;

  /// No description provided for @addressSectionLabel.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get addressSectionLabel;

  /// No description provided for @changeSectionAction.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get changeSectionAction;

  /// No description provided for @editSectionAction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editSectionAction;

  /// No description provided for @noAnswersYet.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش إجابات'**
  String get noAnswersYet;

  /// No description provided for @budgetPageMessage.
  ///
  /// In ar, this message translates to:
  /// **'تقدر تعدّلها بعد العرض.'**
  String get budgetPageMessage;

  /// No description provided for @noQuestionsForRoom.
  ///
  /// In ar, this message translates to:
  /// **'الأوضة دي مالهاش أسئلة هنا — كمّل للمقاسات.'**
  String get noQuestionsForRoom;

  /// No description provided for @questionNeedsGeneric.
  ///
  /// In ar, this message translates to:
  /// **'إيه اللي محتاجه؟'**
  String get questionNeedsGeneric;

  /// No description provided for @shapeQuestion.
  ///
  /// In ar, this message translates to:
  /// **'شكل المطبخ'**
  String get shapeQuestion;

  /// No description provided for @offlineRetrying.
  ///
  /// In ar, this message translates to:
  /// **'بنجرّب نتصل…'**
  String get offlineRetrying;

  /// No description provided for @offlineBanner.
  ///
  /// In ar, this message translates to:
  /// **'مفيش اتصال بالإنترنت. اتأكد من الشبكة وجرّب تاني.'**
  String get offlineBanner;

  /// No description provided for @loadingSlow.
  ///
  /// In ar, this message translates to:
  /// **'التحميل بياخد وقت'**
  String get loadingSlow;

  /// No description provided for @notificationsUnread.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات، {count} غير مقروء'**
  String notificationsUnread(String count);

  /// No description provided for @changeRequestPending.
  ///
  /// In ar, this message translates to:
  /// **'فيه طلب تعديل لسه مستني ردك'**
  String get changeRequestPending;

  /// No description provided for @needsClarification.
  ///
  /// In ar, this message translates to:
  /// **'محتاج توضيح'**
  String get needsClarification;

  /// No description provided for @workshopVisitTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدفع كاش في الورشة'**
  String get workshopVisitTitle;

  /// No description provided for @workshopVisitMessage.
  ///
  /// In ar, this message translates to:
  /// **'منتظرين زيارتك في الورشة.'**
  String get workshopVisitMessage;

  /// No description provided for @rateDelivery.
  ///
  /// In ar, this message translates to:
  /// **'تقييم التسليم'**
  String get rateDelivery;

  /// No description provided for @categoryNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'القسم «{name}» مش متاح دلوقتي، جرّب تاني بعد شوية.'**
  String categoryNotAvailable(String name);

  /// No description provided for @couldNotStart.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نبدأ الطلب، جرّب تاني.'**
  String get couldNotStart;

  /// No description provided for @photoCounter.
  ///
  /// In ar, this message translates to:
  /// **'{index} من {total}'**
  String photoCounter(String index, String total);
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
