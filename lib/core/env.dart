import 'package:flutter/foundation.dart';

/// Compile-time configuration injected with the dart-define-from-file flag.
/// Never put secrets here; the anon key is public by design.
///
/// أرقام وباسورد حساب الاختبار مالهاش أي نسخة في الكود. بتتقرا من
/// --dart-define (أو من env/*.json وقت البناء)، وفاضية معناها «مقفولة».
abstract final class Env {
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://clmrgubicedylcdreqpc.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_F7ucDFeULCxSoyXSfIoGTQ__nejgaKT',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// في بناء الإصدار ممنوع نقع على مشروع التطوير بالغلط: لو الإعدادات
  /// مجتش من --dart-define، البناء بيفشل بصوت عالي بدل ما يوصل للعميل
  /// وهو متوصل بداتابيز تجريبية.
  static void assertReleaseConfigured() {
    if (!kReleaseMode) return;
    const fromDefine = bool.fromEnvironment('SUPABASE_FROM_DEFINE');
    if (!fromDefine) {
      throw StateError(
        'بناء الإصدار لازم ياخد SUPABASE_URL و SUPABASE_ANON_KEY من '
        '--dart-define-from-file، وممنوع يستخدم مشروع التطوير.',
      );
    }
    // بوابة تانية: حساب الاختبار ممنوع يدخل نسخة النشر بأي شكل. لو
    // DEV_BYPASS_* وصلت لبناء release، البناء بيرفض يشتغل خالص بدل ما
    // يشتغل وفيه باب خلفي.
    if (devBypassPhone.isNotEmpty ||
        devBypassEmail.isNotEmpty ||
        devBypassPassword.isNotEmpty) {
      throw StateError(
        'بناء الإصدار جاله DEV_BYPASS_* — الحساب التجريبي ممنوع في نسخة '
        'النشر. شيل المفاتيح دي من ملف الـenv بتاع الإصدار.',
      );
    }
  }

  // TEMP dev bypass: the phone provider is not configured on the dev project
  // yet, so a fixed number + code signs in through a pre-made email account.
  // The three values come from --dart-define (DEV_BYPASS_*): nothing secret
  // is written in the source, and an empty value turns the bypass off.
  // Never compiled into prod (flavor check).
  static const String devBypassPhone = String.fromEnvironment(
    'DEV_BYPASS_PHONE',
  );
  static const String devBypassEmail = String.fromEnvironment(
    'DEV_BYPASS_EMAIL',
  );
  static const String devBypassPassword = String.fromEnvironment(
    'DEV_BYPASS_PASSWORD',
  );

  static bool get isDev => flavor == 'dev';

  /// البوابة مزدوجة: البناء لازم يكون debug، والفليفر dev، والتلاتة
  /// موجودين. في أي بناء release الدالة دي بترجع false مهما كانت القيم،
  /// وفوق كده assertReleaseConfigured بيرفض البناء لو DEV_BYPASS_*
  /// وصلت له أصلًا.
  static bool get devBypassEnabled =>
      kDebugMode &&
      !kReleaseMode &&
      isDev &&
      devBypassPhone.isNotEmpty &&
      devBypassEmail.isNotEmpty &&
      devBypassPassword.isNotEmpty;
}
