/// Strings for the auth screens. No Arabic literal belongs in a widget.
library;

import '../l10n/app_localizations.dart';

abstract final class AuthStrings {
  // login


  // signup

  // forgot password

  // confirm email

  // reset password

  // field validation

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
  static const eWrongCode = 'الكود غلط. جرب تاني';
  static const eCodeExpired = 'الكود انتهت صلاحيته. اطلب كود جديد';
  static const eTooManyOtp = 'محاولات كتير. استنى دقيقة وجرب تاني';
  static const eLinkExpired = 'الرابط انتهت صلاحيته. اطلب رابط جديد';
  static const eSamePassword = 'كلمة السر الجديد لازم يختلف عن القديم';
  static const eSessionEnded = 'انتهت الجلسة. سجّل دخول تاني';
  static const eProviderOff =
      'تسجيل الدخول بجوجل مش متاح دلوقتي. استخدم بريدك وكلمة السر';

  // headlines

  // tagline (login + signup only)

  // forgot tagline (under the lockup)

  // field labels, buttons, footers
  static const changeEmail = 'تغيير الإيميل';
  // success screen

}

/// فحص الإيميل في شاشات الدخول والتسجيل والنسيان. نفس الفحص في التلاتة.
/// فاضي → رسالة الفراغ، وصيغة غلط → رسالة الصيغة (بدل ما تتبعت للسيرفر
/// وترجع برسالة عامة).
/// الرسالتين دول بيستخدموا جوه الملف نفسه كـfallback لو مفيش localizations.
const String _vEmailEmpty = 'اكتب إيميلك';
const String _vEmailInvalid = 'الإيميل مش مظبوط — اتأكد من الصيغة.';

final RegExp _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$');

String? emailFieldError(String value, {AppLocalizations? l10n}) {
  final v = value.trim();
  if (v.isEmpty) return l10n?.authVEmailEmpty ?? _vEmailEmpty;
  if (!_emailPattern.hasMatch(v)) {
    return l10n?.authVEmailInvalid ?? _vEmailInvalid;
  }
  return null;
}


/// قاعدة كلمة السر الواحدة في التطبيق كله (نفس نص AuthStrings.passwordRule):
/// ٨ حروف على الأقل، وفيها رقم أو رمز.
bool passwordRuleOk(String value) =>
    value.length >= 8 && RegExp(r'[^A-Za-z\u0600-\u06FF]').hasMatch(value);
