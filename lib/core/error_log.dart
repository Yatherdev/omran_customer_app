import 'package:flutter/foundation.dart';

/// بيسجّل الخطأ الخام في وضع التطوير بس.
///
/// العميل بيشوف رسالة عربية مفهومة، لكن من غير السطر ده مفيش أي طريقة
/// نعرف سبب الفشل الحقيقي (نت؟ صلاحية؟ خطأ في الدالة على الخادم؟).
void logError(String where, Object error) {
  if (!kDebugMode) return;
  debugPrint('[omran] $where: $error');
}
