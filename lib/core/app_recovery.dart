// التعافي من الأخطاء: الفرق بين «جرّب تاني» و«إعادة تشغيل الشاشة».
//
// - جرّب تاني: بيعيد بناء الواجهة الحالية من غير ما يمسح أي بيانات محمّلة.
//   مناسب لخطأ بناء أو خطأ عرض، وبيخلص في جزء من الثانية.
// - إعادة تشغيل الشاشة: بيرجّع الشاشة اللي العميل واقف عليها من الأول،
//   بيعيد تحميل بياناتها، وبيحافظ على نفس المكان في التطبيق (مش بيرجّعه
//   للرئيسية ولا للسبراش).
//
// التنفيذ: عدّادين بيتقرأوا في جذر التطبيق (main.dart):
//   - [uiEpoch]  → مفتاح على شجرة الواجهة (من غير ما نمسح الـ providers).
//   - [dataEpoch] → مفتاح على ProviderScope (بيصفّر البيانات ويعيد التحميل).
// وبعد إعادة التشغيل بنرجع لآخر مكان اتسجل في [lastLocation].
import 'package:flutter/foundation.dart';

abstract final class AppRecovery {
  /// بيتغير لما نحتاج نعيد بناء الواجهة بس.
  static final ValueNotifier<int> uiEpoch = ValueNotifier<int>(0);

  /// بيتغير لما نحتاج نصفّر البيانات ونعيد التحميل.
  static final ValueNotifier<int> dataEpoch = ValueNotifier<int>(0);

  /// آخر مكان في التطبيق (زي /request/abc/payments). الراوتر بيحدّثه.
  static String lastLocation = '';

  /// المكان اللي لازم نرجعله بعد إعادة التشغيل.
  static String? pendingLocation;

  /// آخر مرة اتعمل فيها إعادة تشغيل — بتمنع الضغط المتكرر.
  static DateTime? _lastRestart;

  static const Duration _restartCooldown = Duration(seconds: 2);

  /// الراوتر بينادي الدالة دي مع كل تغيير مكان.
  static void noteLocation(String location) {
    if (location.isEmpty || location == '/splash') return;
    lastLocation = location;
  }

  /// «جرّب تاني»: إعادة بناء الواجهة الحالية فقط.
  static void rebuildUi() {
    uiEpoch.value = uiEpoch.value + 1;
  }

  /// «إعادة تشغيل الشاشة»: تصفير البيانات + الرجوع لنفس المكان.
  static void restartScreen() {
    final now = DateTime.now();
    final last = _lastRestart;
    if (last != null && now.difference(last) < _restartCooldown) return;
    _lastRestart = now;
    pendingLocation = lastLocation.isEmpty ? null : lastLocation;
    dataEpoch.value = dataEpoch.value + 1;
  }

  /// بينادي عليه اللي بيعيد بناء التطبيق بعد ما يخلص، عشان ياخد المكان
  /// اللي لازم يرجعله مرة واحدة بس.
  static String? takePendingLocation() {
    final value = pendingLocation;
    pendingLocation = null;
    return value;
  }

  /// للاختبارات.
  @visibleForTesting
  static void resetForTest() {
    uiEpoch.value = 0;
    dataEpoch.value = 0;
    lastLocation = '';
    pendingLocation = null;
    _lastRestart = null;
  }
}
