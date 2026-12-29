// قواعد إلغاء الطلب من ناحية العميل.
//
// الخادم (cancel_request) بيرفض الإلغاء من مرحلة التعاقد وطالع. القواعد هنا
// هي نفسها بالحرف، عشان الزرار ما يظهرش في حالة الخادم هيرفضها.
// الشاشة بتسأل الدالة دي، والخادم برضه بيفرضها — مفيش اعتماد على الواجهة.

/// اللي العميل يقدر يعمله في الطلب ده.
enum RequestCancelAction {
  /// مفيش إلغاء: الطلب اتعدّى مرحلة التعاقد أو ملغي خلاص.
  none,

  /// مسودة لسه ما اتبعتتش: تتشال من «المسودات».
  discardDraft,

  /// طلب مرسل ولسه ما اتعاقدش: يتلغي.
  cancelRequest,
}

/// نفس الحالات اللي public.cancel_request بيرفضها.
const Set<String> blockedCancelStatuses = <String>{
  'contracted',
  'in_production',
  'ready_for_delivery',
  'delivered',
  'closed',
  'cancelled',
};

/// قرار الإلغاء للطلب ده.
RequestCancelAction cancelActionFor({
  required String status,
  required bool draft,
}) {
  if (blockedCancelStatuses.contains(status)) return RequestCancelAction.none;
  if (draft || status == 'draft') return RequestCancelAction.discardDraft;
  return RequestCancelAction.cancelRequest;
}

/// رسالة الخطأ اللي تظهر للعميل لو الخادم رفض الإلغاء.
/// بتقرا كود الخطأ من غير ما تستورد أي حاجة من Supabase.
///
/// العربي هو الافتراضي؛ [isArabic] بيتحدد من لغة الشاشة.
String cancelErrorMessage(Object error, {bool isArabic = true}) {
  final text = error.toString();
  if (text.contains('cannot_cancel_at_this_stage')) {
    return isArabic
        ? 'الطلب وصل لمرحلة مينفعش تتلغي منها. كلمنا لو محتاج تلغيه.'
        : 'The request has reached a stage where it cannot be cancelled. '
            'Message us if you need to cancel it.';
  }
  if (text.contains('not_allowed') || text.contains('not_owner')) {
    return isArabic
        ? 'مش مسموح تلغي الطلب ده.'
        : 'You are not allowed to cancel this request.';
  }
  if (text.contains('request_not_found')) {
    return isArabic ? 'الطلب مش موجود.' : 'The request does not exist.';
  }
  return isArabic
      ? 'مش قادرين نلغي، جرّب تاني.'
      : 'We cannot cancel right now. Try again.';
}
