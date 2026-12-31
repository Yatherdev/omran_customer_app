import 'package:flutter/foundation.dart';

/// Compile-time configuration injected with the dart-define-from-file flag.
/// Never put secrets here; the anon key is public by design.
///
/// مفيش أي عنوان مشروع ولا مفتاح مكتوب في الكود — لا في السورس ولا كقيمة
/// افتراضية. كل حاجة بتيجي من --dart-define (أو من env/*.json وقت البناء)،
/// وفاضية معناها «مفيش إعدادات». البوابة تحت هي اللي بتمنع التطبيق من إنه
/// يقوم بإعدادات ناقصة بدل ما يقع على مشروع التطوير بالغلط.
abstract final class Env {
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// أسماء المتغيرات الناقصة بالظبط، عشان رسالة الفشل تقول إيه المطلوب
  /// مش «الإعدادات ناقصة» وبس.
  static List<String> get missingSupabaseDefines => <String>[
        if (supabaseUrl.isEmpty) 'SUPABASE_URL',
        if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
      ];

  /// رسالة واحدة بيستخدمها الحارس: الناقص بالاسم، والأمر اللي يوفّره،
  /// ومكان ملف التطوير المحلي.
  static String get missingSupabaseMessage =>
      'إعدادات Supabase ناقصة: ${missingSupabaseDefines.join(' و ')}. '
      'مفيش عنوان مشروع ولا مفتاح افتراضي في الكود، فالتطبيق مش هيقوم '
      'من غيرهم. ابعتهم مع البناء: '
      'flutter build appbundle --dart-define-from-file=env/prod.json — '
      'وللتطوير المحلي: flutter run --dart-define-from-file=env/dev.json '
      '(شوف env/README.md و env/dev.example.json).';

  /// البوابة الوحيدة لإعدادات البناء.
  ///
  /// أول حاجة: الإعدادات نفسها. من غيرها التطبيق بيقف هنا في أي بناء —
  /// debug أو release — بدل ما يشتغل على مشروع التطوير وهو مش قاصد.
  /// وبعد كده قواعد الإصدار: حساب الاختبار ممنوع يدخل نسخة النشر.
  ///
  /// مفيش فحص تاني بيقول «القيم لازم تكون جاية من --dart-define»: من غير
  /// أي قيمة افتراضية في الكود، أي قيمة موجودة أصلها من --dart-define.
  static void assertReleaseConfigured() {
    if (!isSupabaseConfigured) {
      throw StateError(missingSupabaseMessage);
    }
    if (!kReleaseMode) return;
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
