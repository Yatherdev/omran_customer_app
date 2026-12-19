// سجل الأخطاء: كل فشل بيتسجل بمكانه (الشاشة + العملية + الكود) عشان يبان
// الغلط فين بالظبط، من غير ما يشوف العميل أي تفصيل تقني.
//
// مفيش شبكة ومفيش داتابيز هنا: السجل في الذاكرة (آخر ٦٠ خطأ) + طباعة في
// وضع التطوير. الهدف إن أي شكوى من العميل تتحول لسطر واحد نعرف منه الشاشة
// والكود، مش وصف شفهي.
import 'package:flutter/foundation.dart';

import 'app_failure.dart';
import 'offline_status.dart';

/// خطأ واحد مسجّل.
class AppErrorRecord {
  const AppErrorRecord({
    required this.at,
    required this.screen,
    required this.operation,
    required this.code,
    required this.kind,
    required this.message,
    required this.technical,
    this.projectCode = '',
    this.fatal = false,
  });

  final DateTime at;

  /// اسم الشاشة أو المكان اللي ظهر فيه الخطأ (زي home_shell أو transfer_screen).
  final String screen;

  /// العملية اللي فشلت (زي fetch_my_requests).
  final String operation;

  /// الكود المختصر اللي اتعرض للعميل.
  final String code;

  /// كود المشروع الخام لو موجود.
  final String projectCode;

  final AppFailureKind kind;

  /// الرسالة اللي العميل شافها.
  final String message;

  /// نص الخطأ الأصلي. للسجل بس.
  final String technical;

  /// خطأ كسر الشجرة (build) مش خطأ عملية عادية.
  final bool fatal;

  /// سطر واحد للسجل: الوقت، الشاشة، العملية، الكود.
  String get line {
    final t = at.toIso8601String().substring(11, 19);
    final where = screen.isEmpty ? '?' : screen;
    final op = operation.isEmpty ? '?' : operation;
    final extra = projectCode.isEmpty ? '' : ' ($projectCode)';
    return '$t  $where/$op  [$code]$extra${fatal ? ' FATAL' : ''}';
  }

  @override
  String toString() => '$line  $technical';
}

/// السجل الوحيد في التطبيق.
class AppErrorReporter {
  AppErrorReporter._();

  static final AppErrorReporter instance = AppErrorReporter._();

  static const int _maxRecords = 60;

  final List<AppErrorRecord> _records = <AppErrorRecord>[];

  /// آخر شاشة دخلها العميل — بنستخدمها لو الشاشة مكتبتش اسمها.
  String _currentScreen = '';

  /// آخر كود ظهر — بيتعرض في شاشة الخطأ عشان الدعم يلاقيه.
  String _lastCode = '';

  /// سجّل إن العميل دخل شاشة (breadcrumb للسجل).
  void enterScreen(String name) {
    if (name.isEmpty) return;
    _currentScreen = name;
  }

  String get currentScreen => _currentScreen;

  String get lastCode => _lastCode;

  /// الأخطاء اللي اتسجلت من الأقدم للأحدث (آخر خطأ في آخر القايمة).
  List<AppErrorRecord> get records => List<AppErrorRecord>.unmodifiable(_records);

  int get count => _records.length;

  AppErrorRecord? get last => _records.isEmpty ? null : _records.last;

  /// سجّل خطأ عملية. بيرجّع [AppFailure] جاهز للعرض عشان الشاشة تستخدمه
  /// على طول من غير ما تحوّل تاني.
  AppFailure report({
    required String operation,
    Object? error,
    AppFailure? failure,
    String screen = '',
    StackTrace? stack,
    bool fatal = false,
  }) {
    final f = failure ?? failureFrom(error ?? StateError('unknown'), operation: operation);
    // فشل الشبكة هو اللي بيولّع شريط «مفيش اتصال» في الهيدر.
    if (f.isOffline) OfflineStatus.instance.markOffline();
    final where = screen.isEmpty ? _currentScreen : screen;

    // نفس الخطأ في نفس العملية خلال ثانية: مش بنكرره في السجل (الشاشة الحمرا
    // بتتبني أكتر من مرة في الثانية)، بس بنرجع نفس الفشل للعرض.
    final previous = _records.isEmpty ? null : _records.last;
    final now = DateTime.now();
    final duplicate = previous != null &&
        previous.technical == f.technical &&
        previous.operation == operation &&
        now.difference(previous.at) < const Duration(seconds: 1);
    if (duplicate) {
      _lastCode = f.code;
      return f;
    }

    final record = AppErrorRecord(
      at: now,
      screen: where,
      operation: operation,
      code: f.code,
      projectCode: f.projectCode,
      kind: f.kind,
      message: f.message,
      technical: f.technical,
      fatal: fatal,
    );
    _records.add(record);
    if (_records.length > _maxRecords) _records.removeAt(0);
    _lastCode = f.code;

    if (kDebugMode) {
      debugPrint('[omran] ${record.line}');
      if (f.technical.isNotEmpty) debugPrint('[omran]   ${f.technical}');
      if (stack != null) debugPrint('$stack');
    }
    return f;
  }

  /// خطأ كسر بناء شاشة (الشاشة الحمرا القديمة). بيتسجل مع اسم الشاشة اللي
  /// وقعت، وبيرجع نفس الفشل اللي بيتعرض في [AppBrokenView].
  AppFailure reportBuildError(FlutterErrorDetails details, {String screen = ''}) {
    final error = details.exception;
    return report(
      operation: 'build',
      error: error,
      screen: screen,
      stack: details.stack,
      fatal: true,
    );
  }

  /// آخر السجل كنص واحد — يتحط في رسالة الدعم.
  String dump() {
    if (_records.isEmpty) return 'مفيش أخطاء مسجلة.';
    final buffer = StringBuffer();
    for (final r in _records) {
      buffer.writeln(r.line);
      if (r.technical.isNotEmpty) buffer.writeln('    ${r.technical}');
    }
    return buffer.toString();
  }

  void clear() {
    _records.clear();
    _lastCode = '';
  }

  /// للاختبارات: بيصفّر السجل والشاشة الحالية.
  @visibleForTesting
  void resetForTest() {
    clear();
    _currentScreen = '';
  }
}
