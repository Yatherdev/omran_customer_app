// ترجمة الأخطاء: مكان واحد بيحوّل أي خطأ (Supabase / Postgres / شبكة / وقت /
// صلاحية / RLS / مش موجود / تحقق) لرسالة عربية مفهومة + كود مختصر.
//
// القواعد:
// - الشاشة مبتبصش على نوع الاستثناء بنفسها، ولا بتكتب رسالة عربية من عندها.
// - الرسالة اللي بتوصل للعميل مفيهاش أي تفصيل تقني ولا إنجليزي ولا اسم جدول.
// - الكود المختصر بيظهر تحت الرسالة صغير، عشان لو العميل كلّم الدعم نقدر
//   نلاقي الخطأ في السجل من غير ما نطلب منه يوصف الشاشة.
import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_failure_codes.dart';
import 'app_failure_messages_en.dart';

export 'app_failure_codes.dart';
export 'app_failure_messages_en.dart';

/// نوع الفشل. الشاشة بتستخدمه عشان تختار الشكل (مفيش نت / مش موجود / فشل تحميل).
class AppFailure implements Exception {
  const AppFailure({
    required this.kind,
    required String message,
    this.messageEn,
    required this.code,
    this.operation = '',
    this.projectCode = '',
    this.technical = '',
    this.retryable = true,
  }) : messageAr = message;

  /// نوع الفشل.
  final AppFailureKind kind;

  /// الرسالة العربية اللي العميل بيقراها.
  final String messageAr;

  /// نفس الرسالة بالإنجليزي. لو مش موجودة بنعرض العربي.
  final String? messageEn;

  /// اللغة اللي التطبيق شغال بيها دلوقتي. LocaleController هو المكان الوحيد
  /// اللي بيكتبها، عشان أي فشل بيتولد في طبقة البيانات يطلع بلغة الشاشة من
  /// غير ما كل شاشة تختار بنفسها.
  static bool _isArabic = true;

  /// بيتنادى من LocaleController عند كل تغيير لغة.
  static void useLanguage(String code) => _isArabic = code != 'en';

  /// هل التطبيق شغال بالعربي دلوقتي؟
  static bool get isArabic => _isArabic;

  /// الرسالة اللي تتعرض للعميل بلغة التطبيق الحالية.
  String get message => messageFor(_isArabic);

  /// الرسالة بلغة محددة.
  String messageFor(bool isArabic) =>
      isArabic ? messageAr : (messageEn ?? messageAr);

  /// كود مختصر يظهر تحت الرسالة: NET / TIME / SRV / AUTH / PERM / 404 /
  /// VAL / CONF / UNK، أو كود المشروع نفسه زي PAY-SPLIT أو SLOT-FULL.
  final String code;

  /// العملية اللي فشلت (اسم الدالة) — للسجل بس، مش للعميل.
  final String operation;

  /// كود المشروع الخام كما رفعه الخادم (pay_split_missing مثلاً).
  final String projectCode;

  /// نص الخطأ الأصلي — للسجل بس.
  final String technical;

  /// هل «جرّب تاني» منطقي مع الفشل ده؟
  final bool retryable;

  bool get isOffline => kind == AppFailureKind.offline;
  bool get isNotFound => kind == AppFailureKind.notFound;

  @override
  String toString() =>
      'AppFailure(${kind.name}, code=$code, project=$projectCode, op=$operation)';
}

/// كود مختصر + رسالة عربية لكل كود من أكواد المشروع اللي الخادم بيرفعها
/// (raise exception) في الميجريشنز. المفاتيح بنفس النص اللي بيوصل في رسالة
/// PostgrestException.

/// الكود المختصر الافتراضي لكل نوع.
String _defaultShort(AppFailureKind kind) => switch (kind) {
  AppFailureKind.offline => 'NET',
  AppFailureKind.timeout => 'TIME',
  AppFailureKind.server => 'SRV',
  AppFailureKind.auth => 'AUTH',
  AppFailureKind.permission => 'PERM',
  AppFailureKind.notFound => '404',
  AppFailureKind.validation => 'VAL',
  AppFailureKind.conflict => 'CONF',
  AppFailureKind.unknown => 'UNK',
};

/// الرسالة العربية الافتراضية لكل نوع.
String _defaultMessage(AppFailureKind kind) => switch (kind) {
  AppFailureKind.offline => 'مفيش اتصال بالإنترنت. اتأكد من الشبكة وجرّب تاني.',
  AppFailureKind.timeout => 'الاتصال بطيء ومردش في الوقت. جرّب تاني.',
  AppFailureKind.server => 'حصلت مشكلة عندنا. جرّب تاني بعد شوية.',
  AppFailureKind.auth => 'لازم تسجل دخول تاني عشان نكمّل.',
  AppFailureKind.permission => 'مش مسموح لك بالإجراء ده.',
  AppFailureKind.notFound => 'الحاجة اللي بتدور عليها مش موجودة.',
  AppFailureKind.validation => 'فيه بيانات ناقصة أو مش مظبوطة.',
  AppFailureKind.conflict => 'الحالة اتغيرت. افتح الصفحة تاني وجرّب.',
  AppFailureKind.unknown => 'حصلت مشكلة مش متوقعة. جرّب تاني.',
};

/// هل الكود من أكواد المشروع المعروفة؟
bool isKnownProjectCode(String code) => kProjectCodes.containsKey(code);

/// أكواد المشروع مرتّبة من الأطول للأقصر، عشان الكود المركّب (forbidden: owner
/// only) ياخد أولوية على الجزء اللي جواه (forbidden).
final List<String> _codesLongestFirst = kProjectCodes.keys.toList()
  ..sort((String a, String b) => b.length.compareTo(a.length));

/// أول كود مشروع معروف موجود جوه نص الخطأ.
///
/// الخادم بيرفع `raise exception 'slot_full'`، و Supabase بيرجّعه في
/// `message`. البحث بيحصل على حدود الكلمة: `forbidden_columns` مش بتتحسب
/// `forbidden`، و`not_current_offer` مش بتتحسب `offer_not_open`.
String projectCodeOf(String haystack) {
  if (haystack.isEmpty) return '';
  final lower = haystack.toLowerCase();
  for (final code in _codesLongestFirst) {
    final pattern = RegExp(
      '(^|[^a-z0-9_])${RegExp.escape(code)}([^a-z0-9_]|\$)',
    );
    if (pattern.hasMatch(lower)) return code;
  }
  return '';
}

/// المكان الوحيد اللي بيحوّل أي خطأ لـ [AppFailure].
AppFailure failureFrom(Object error, {String operation = ''}) {
  String technical = error.toString();
  String hay = technical.toLowerCase();
  String status = '';
  String pgCode = '';

  if (error is AppFailure) return error;

  if (error is PostgrestException) {
    pgCode = error.code ?? '';
    technical = 'PostgrestException(${error.code}): ${error.message}';
    hay = '${error.code ?? ''} ${error.message}'.toLowerCase();
  } else if (error is AuthException) {
    status = error.statusCode ?? '';
    // الكود (invalid_credentials / otp_expired ...) بيوصل جوه الرسالة نفسها،
    // فبنفتش على الرسالة كلها مش على حقل كود ممكن يبقى فاضي.
    technical = 'AuthException($status): ${error.message}';
    hay = '$status ${error.message}'.toLowerCase();
  } else if (error is SocketException) {
    return AppFailure(
      kind: AppFailureKind.offline,
      message: _defaultMessage(AppFailureKind.offline),
      messageEn: kFailureKindMessagesEn[AppFailureKind.offline]!,
      code: _defaultShort(AppFailureKind.offline),
      operation: operation,
      technical: technical,
    );
  } else if (error is TimeoutException) {
    return AppFailure(
      kind: AppFailureKind.timeout,
      message: _defaultMessage(AppFailureKind.timeout),
      messageEn: kFailureKindMessagesEn[AppFailureKind.timeout]!,
      code: _defaultShort(AppFailureKind.timeout),
      operation: operation,
      technical: technical,
    );
  } else if (error is HandshakeException) {
    return AppFailure(
      kind: AppFailureKind.offline,
      message: 'الاتصال مش آمن أو مقطوع. جرّب شبكة تانية.',
      messageEn: kFailureEnHandshake,
      code: 'NET',
      operation: operation,
      technical: technical,
    );
  } else if (error is FormatException) {
    return AppFailure(
      kind: AppFailureKind.validation,
      message: _defaultMessage(AppFailureKind.validation),
      messageEn: kFailureKindMessagesEn[AppFailureKind.validation]!,
      code: _defaultShort(AppFailureKind.validation),
      operation: operation,
      technical: technical,
    );
  }

  // 1) كود من أكواد المشروع.
  final project = projectCodeOf(hay);
  if (project.isNotEmpty) {
    final known = kProjectCodes[project]!;
    return AppFailure(
      kind: known.kind,
      message: known.message,
      messageEn: kProjectCodeMessagesEn[project] ?? known.message,
      code: known.short,
      operation: operation,
      projectCode: project,
      technical: technical,
      retryable: known.retryable,
    );
  }

  // 2) الشبكة.
  if (hay.contains('socketexception') ||
      hay.contains('clientexception') ||
      hay.contains('failed host lookup') ||
      hay.contains('network is unreachable') ||
      hay.contains('connection refused') ||
      hay.contains('connection closed') ||
      hay.contains('xmlhttprequest error') ||
      hay.contains('no address associated')) {
    return AppFailure(
      kind: AppFailureKind.offline,
      message: _defaultMessage(AppFailureKind.offline),
      messageEn: kFailureKindMessagesEn[AppFailureKind.offline]!,
      code: 'NET',
      operation: operation,
      technical: technical,
    );
  }

  // 3) الوقت.
  if (hay.contains('timeout') || hay.contains('timed out')) {
    return AppFailure(
      kind: AppFailureKind.timeout,
      message: _defaultMessage(AppFailureKind.timeout),
      messageEn: kFailureKindMessagesEn[AppFailureKind.timeout]!,
      code: 'TIME',
      operation: operation,
      technical: technical,
    );
  }

  // 4) المصادقة.
  if (hay.contains('invalid_credentials') ||
      hay.contains('invalid login') ||
      hay.contains('invalid_grant') ||
      hay.contains('email_not_confirmed') ||
      hay.contains('email not confirmed') ||
      hay.contains('jwt expired') ||
      hay.contains('invalid jwt') ||
      hay.contains('session_not_found') ||
      hay.contains('refresh_token') ||
      status == '401') {
    return AppFailure(
      kind: AppFailureKind.auth,
      message: _defaultMessage(AppFailureKind.auth),
      messageEn: kFailureKindMessagesEn[AppFailureKind.auth]!,
      code: 'AUTH',
      operation: operation,
      technical: technical,
    );
  }

  // 5) الصلاحيات / RLS.
  if (hay.contains('permission denied') ||
      hay.contains('row-level security') ||
      hay.contains('row level security') ||
      hay.contains('insufficient privilege') ||
      hay.contains('rls') ||
      pgCode == '42501' ||
      status == '403') {
    return AppFailure(
      kind: AppFailureKind.permission,
      message: 'مش مسموح لك بالإجراء ده.',
      messageEn: kFailureKindMessagesEn[AppFailureKind.permission]!,
      code: 'PERM',
      operation: operation,
      technical: technical,
    );
  }

  // 6) مش موجود.
  if (hay.contains('pgrst116') ||
      hay.contains('no rows') ||
      hay.contains('0 rows') ||
      status == '404' ||
      pgCode == 'PGRST116') {
    return AppFailure(
      kind: AppFailureKind.notFound,
      message: _defaultMessage(AppFailureKind.notFound),
      messageEn: kFailureKindMessagesEn[AppFailureKind.notFound]!,
      code: '404',
      operation: operation,
      technical: technical,
    );
  }

  // 7) تحقق / تكرار.
  if (pgCode == '23505' || hay.contains('duplicate key')) {
    return AppFailure(
      kind: AppFailureKind.conflict,
      message: 'الحاجة دي مسجلة قبل كده.',
      messageEn: kFailureEnDuplicate,
      code: 'CONF',
      operation: operation,
      technical: technical,
    );
  }
  if (pgCode == '23502' || pgCode == '23514' || pgCode == '22P02') {
    return AppFailure(
      kind: AppFailureKind.validation,
      message: _defaultMessage(AppFailureKind.validation),
      messageEn: kFailureKindMessagesEn[AppFailureKind.validation]!,
      code: 'VAL',
      operation: operation,
      technical: technical,
    );
  }
  if (status == '429' ||
      hay.contains('rate limit') ||
      hay.contains('too many requests')) {
    return AppFailure(
      kind: AppFailureKind.server,
      message: 'طلبات كتير في وقت قصير. استنى شوية وجرّب تاني.',
      messageEn: kFailureEnRate,
      code: 'RATE',
      operation: operation,
      technical: technical,
      retryable: true,
    );
  }
  if (hay.contains('payload too large') ||
      hay.contains('file size') ||
      hay.contains('exceeded the maximum')) {
    return AppFailure(
      kind: AppFailureKind.validation,
      message: 'الملف كبير. جرّب صورة أصغر.',
      messageEn: kFailureEnSize,
      code: 'SIZE',
      operation: operation,
      technical: technical,
      retryable: true,
    );
  }

  // 8) خطأ في الكود نفسه (build / type / index) — بيتسجل عشان يتصلح.
  if (error is TypeError ||
      error is NoSuchMethodError ||
      error is RangeError ||
      error is StateError ||
      error is AssertionError) {
    return AppFailure(
      kind: AppFailureKind.unknown,
      message: _defaultMessage(AppFailureKind.unknown),
      messageEn: kFailureKindMessagesEn[AppFailureKind.unknown]!,
      code: 'UNK',
      operation: operation,
      technical: technical,
    );
  }

  // 9) أي حاجة تانية من الخادم.
  if (error is PostgrestException) {
    return AppFailure(
      kind: AppFailureKind.server,
      message: _defaultMessage(AppFailureKind.server),
      messageEn: kFailureKindMessagesEn[AppFailureKind.server]!,
      code: 'SRV',
      operation: operation,
      technical: technical,
      retryable: true,
    );
  }

  return AppFailure(
    kind: AppFailureKind.unknown,
    message: _defaultMessage(AppFailureKind.unknown),
    messageEn: kFailureKindMessagesEn[AppFailureKind.unknown]!,
    code: 'UNK',
    operation: operation,
    technical: technical,
  );
}
