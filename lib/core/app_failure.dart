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

/// نوع الفشل. الشاشة بتستخدمه عشان تختار الشكل (مفيش نت / مش موجود / فشل تحميل).
enum AppFailureKind {
  offline,
  timeout,
  server,
  auth,
  permission,
  notFound,
  validation,
  conflict,
  unknown,
}

/// فشل واحد جاهز للعرض والتسجيل.
class AppFailure implements Exception {
  const AppFailure({
    required this.kind,
    required this.message,
    required this.code,
    this.operation = '',
    this.projectCode = '',
    this.technical = '',
    this.retryable = true,
  });

  /// نوع الفشل.
  final AppFailureKind kind;

  /// الرسالة العربية اللي العميل بيقراها.
  final String message;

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
class KnownCode {
  const KnownCode(
    this.short,
    this.message,
    this.kind, {
    this.retryable = false,
  });
  final String short;
  final String message;
  final AppFailureKind kind;
  final bool retryable;
}

const Map<String, KnownCode> kProjectCodes = <String, KnownCode>{
  // المعاينة والمقاسات (inspection_flow).
  'inspection_exists': KnownCode(
    'INSP',
    'عندك طلب معاينة شغّال بالفعل — استنى تأكيد الميعاد أو الغيه الأول.',
    AppFailureKind.conflict,
  ),
  'inspection_already_done': KnownCode(
    'INSP-DONE',
    'المعاينة اتعملت خلاص، مش محتاج تحجز تاني.',
    AppFailureKind.conflict,
  ),
  'inspection_locked': KnownCode(
    'INSP-24H',
    'الميعاد قرب (أقل من ٢٤ ساعة) — كلّمنا في المحادثة والشركة هتعيد الجدولة.',
    AppFailureKind.conflict,
  ),
  'inspection_not_cancellable': KnownCode(
    'INSP-STATE',
    'المعاينة اتأكدت أو خلصت — مش ممكن تتلغي من هنا. كلّمنا في المحادثة.',
    AppFailureKind.conflict,
  ),
  'not_inspection': KnownCode(
    'INSP-KIND',
    'الحجز ده مش معاينة.',
    AppFailureKind.validation,
  ),
  'address_required': KnownCode(
    'ADDR',
    'اكتب العنوان اللي المعاينة تروحه.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'delivery_not_recorded': KnownCode(
    'DELIV',
    'التسليم لسه متسجلش عند عمران — التقييم بيفتح بعد التسليم.',
    AppFailureKind.conflict,
  ),
  // الدفعات
  'pay_split_missing': KnownCode(
    'PAY-SPLIT',
    'العرض محتاج نسب الدفعات قبل الاعتماد. كلّم الفريق.',
    AppFailureKind.server,
  ),
  'pay_split_not_100': KnownCode(
    'PAY-SPLIT-100',
    'نسب الدفعات مش مظبوطة على العرض. كلّم الفريق.',
    AppFailureKind.server,
  ),
  'pay_split_zero_stage': KnownCode(
    'PAY-SPLIT-0',
    'فيه دفعة نسبتها صفر. كلّم الفريق قبل ما تعتمد.',
    AppFailureKind.server,
  ),
  'deposit_missing': KnownCode(
    'DEPOSIT',
    'مفيش دفعة مقدمة محددة على العرض. كلّم الفريق.',
    AppFailureKind.server,
  ),
  'payment_not_payable': KnownCode(
    'PAY-STATE',
    'الدفعة دي مش قابلة للدفع في حالتها الحالية. افتح صفحة دفعات الطلب.',
    AppFailureKind.conflict,
  ),
  'no_outstanding': KnownCode(
    'PAY-NONE',
    'مفيش مبلغ مستحق عليك دلوقتي.',
    AppFailureKind.conflict,
  ),
  'not_cash_payment': KnownCode(
    'PAY-CASH',
    'الدفعة دي مش دفع كاش في الورشة.',
    AppFailureKind.validation,
  ),

  // المواعيد
  'slot_full': KnownCode(
    'SLOT-FULL',
    'الميعاد ده اتملى. اختار ميعاد تاني.',
    AppFailureKind.conflict,
    retryable: true,
  ),
  'slot_not_free': KnownCode(
    'SLOT-TAKEN',
    'الميعاد ده مش متاح. اختار ميعاد تاني.',
    AppFailureKind.conflict,
    retryable: true,
  ),
  'slot_taken': KnownCode(
    'SLOT-TAKEN',
    'الميعاد ده اتحجز. اختار ميعاد تاني.',
    AppFailureKind.conflict,
    retryable: true,
  ),
  'slot_in_past': KnownCode(
    'SLOT-PAST',
    'الميعاد ده فات. اختار ميعاد جديد.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'visit_in_past': KnownCode(
    'VISIT-PAST',
    'ميعاد الزيارة فات. اختار ميعاد جديد.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'booking_exists': KnownCode(
    'BOOKING',
    'فيه حجز قايم بالفعل على الطلب ده.',
    AppFailureKind.conflict,
  ),
  'visit_not_cancellable': KnownCode(
    'VISIT-LOCK',
    'مش بنقدر نلغي الزيارة دي دلوقتي. كلّم الفريق.',
    AppFailureKind.conflict,
  ),
  'bad_date': KnownCode(
    'DATE',
    'التاريخ مش مقبول. اختار تاريخ تاني.',
    AppFailureKind.validation,
    retryable: true,
  ),

  // العروض
  'offer_expired': KnownCode(
    'OFFER-EXPIRED',
    'العرض ده انتهت صلاحيته.',
    AppFailureKind.conflict,
  ),
  'offer_not_open': KnownCode(
    'OFFER-CLOSED',
    'العرض ده مش مفتوح للاعتماد دلوقتي.',
    AppFailureKind.conflict,
  ),
  'not_current_offer': KnownCode(
    'OFFER-OLD',
    'العرض ده مش آخر نسخة. افتح أحدث عرض.',
    AppFailureKind.conflict,
  ),
  'quote_locked': KnownCode(
    'QUOTE-LOCK',
    'العرض مقفول بعد الاعتماد. أي تعديل يبقى طلب تغيير.',
    AppFailureKind.conflict,
  ),
  'quote_already_sent': KnownCode(
    'QUOTE-SENT',
    'العرض اتبعت خلاص للعميل.',
    AppFailureKind.conflict,
  ),
  'quote_not_found': KnownCode(
    'QUOTE-404',
    'مش لاقيين العرض ده.',
    AppFailureKind.notFound,
  ),
  'quote_required': KnownCode(
    'QUOTE-FIRST',
    'محتاج عرض سعر معتمد الأول.',
    AppFailureKind.validation,
  ),
  'quote_has_no_items': KnownCode(
    'QUOTE-EMPTY',
    'العرض مفيهوش بنود. كلّم الفريق.',
    AppFailureKind.server,
  ),
  'quote_total_is_zero': KnownCode(
    'QUOTE-ZERO',
    'إجمالي العرض صفر. كلّم الفريق.',
    AppFailureKind.server,
  ),
  'quote_not_accepted': KnownCode(
    'QUOTE-NOT-OK',
    'العرض مش معتمد لسه.',
    AppFailureKind.conflict,
  ),
  'quote_not_cancellable': KnownCode(
    'QUOTE-LOCK',
    'مش بنقدر نلغي العرض ده دلوقتي.',
    AppFailureKind.conflict,
  ),
  'version_not_found': KnownCode(
    'VERSION-404',
    'نسخة العرض دي مش موجودة.',
    AppFailureKind.notFound,
  ),
  'version_not_open': KnownCode(
    'VERSION-CLOSED',
    'نسخة العرض دي مش مفتوحة.',
    AppFailureKind.conflict,
  ),
  'terms_required': KnownCode(
    'TERMS',
    'لازم توافق على الشروط الأول.',
    AppFailureKind.validation,
    retryable: true,
  ),

  // الطلب
  'request_not_found': KnownCode(
    'REQ-404',
    'مش لاقيين الطلب ده.',
    AppFailureKind.notFound,
  ),
  'request_already_submitted': KnownCode(
    'REQ-SENT',
    'الطلب ده اتبعت خلاص.',
    AppFailureKind.conflict,
  ),
  'category_required': KnownCode(
    'REQ-CAT',
    'اختار نوع الطلب الأول.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'rooms_required': KnownCode(
    'REQ-ROOMS',
    'الطلب محتاج أوضة واحدة على الأقل.',
    AppFailureKind.validation,
    retryable: true,
  ),
  // القاعدة بترفض أي أوضة تانية على نفس الطلب — الطلب بياخد أوضة واحدة.
  'one_room_per_request': KnownCode(
    'REQ-ONE-ROOM',
    'الطلب الواحد بياخد أوضة واحدة. ابدأ طلب جديد للأوضة التانية.',
    AppFailureKind.validation,
  ),
  // التسليم بيتسجل من مرحلة التسليم بصورها، مش من غير دليل مصوّر.
  'delivery_photos_required': KnownCode(
    'DEL-PHOTOS',
    'التسليم محتاج صورة واحدة على الأقل على مرحلة التسليم قبل ما يتسجل.',
    AppFailureKind.validation,
  ),
  'category_required_for_room': KnownCode(
    'REQ-CAT-ROOM',
    'الأوضة دي محتاجة قسم. اختار القسم تاني.',
    AppFailureKind.validation,
  ),
  'missing_category': KnownCode(
    'REQ-CAT-ROOM',
    'الأوضة دي محتاجة قسم. اختار القسم تاني.',
    AppFailureKind.validation,
  ),
  'required_photos_missing': KnownCode(
    'REQ-PHOTOS',
    'فيه صور مطلوبة ناقصة. كمّل صور الطلب الأول.',
    AppFailureKind.validation,
    retryable: true,
  ),
  // الطلب اتقفل بعد الإرسال: إعادة المحاولة مش هتحل حاجة.
  'request_locked': KnownCode(
    'REQ-LOCK',
    'الطلب اتقفل بعد الإرسال. أي تعديل يبقى طلب تغيير من الفريق.',
    AppFailureKind.conflict,
  ),
  'not_signed_in': KnownCode(
    'AUTH',
    'سجل دخولك تاني عشان نكمل.',
    AppFailureKind.auth,
  ),
  'receipt_not_issued': KnownCode(
    'RECEIPT',
    'الإيصال لسه ما اتصدرش. استنى لحظة وجرّب تاني.',
    AppFailureKind.conflict,
  ),
  'warranty_months_out_of_range': KnownCode(
    'WARRANTY',
    'مدة الضمان لازم تكون من ٦ إلى ٦٠ شهر.',
    AppFailureKind.validation,
  ),
  'work_type_required': KnownCode(
    'REQ-TYPE',
    'اختار نوع الشغل الأول.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'photo_not_found': KnownCode(
    'PHOTO-404',
    'الصورة دي مش موجودة.',
    AppFailureKind.notFound,
  ),
  'draft_exists': KnownCode(
    'REQ-DRAFT',
    'فيه مسودة قايمة بالفعل للطلب ده.',
    AppFailureKind.conflict,
  ),
  'not_draft': KnownCode(
    'REQ-NOTDRAFT',
    'الطلب ده مش مسودة.',
    AppFailureKind.conflict,
  ),
  'media_required': KnownCode(
    'MEDIA',
    'لازم صورة أو مرفق مع الرسالة دي.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'bad_storage_path': KnownCode(
    'STORAGE',
    'مش قادرين نرفع الملف ده. جرّب صورة تانية.',
    AppFailureKind.validation,
    retryable: true,
  ),

  // الاعتماد والتغييرات
  'change_pending': KnownCode(
    'CHANGE-PENDING',
    'فيه طلب تغيير مفتوح بالفعل.',
    AppFailureKind.conflict,
  ),
  'change_already_pending': KnownCode(
    'CHANGE-PENDING',
    'فيه طلب تغيير مفتوح بالفعل.',
    AppFailureKind.conflict,
  ),
  'not_waiting_for_customer': KnownCode(
    'REVIEW-STATE',
    'الطلب مش مستني ردك دلوقتي.',
    AppFailureKind.conflict,
  ),
  'not_under_review': KnownCode(
    'REVIEW-STATE',
    'الطلب مش تحت المراجعة دلوقتي.',
    AppFailureKind.conflict,
  ),
  'not_pending_review': KnownCode(
    'REVIEW-STATE',
    'الطلب مش في انتظار المراجعة دلوقتي.',
    AppFailureKind.conflict,
  ),
  'already_decided': KnownCode(
    'DECIDED',
    'القرار ده اتاخد قبل كده.',
    AppFailureKind.conflict,
  ),
  'already_resolved': KnownCode(
    'RESOLVED',
    'الحالة دي اتحلت قبل كده.',
    AppFailureKind.conflict,
  ),
  'already_recorded': KnownCode(
    'RECORDED',
    'اتسجل قبل كده.',
    AppFailureKind.conflict,
  ),
  'already_rated': KnownCode(
    'RATED',
    'قيّمت المحادثة دي قبل كده.',
    AppFailureKind.conflict,
  ),
  'verification_already_pending': KnownCode(
    'VERIFY-PENDING',
    'فيه طلب تحقق مفتوح بالفعل.',
    AppFailureKind.conflict,
  ),
  'cannot_cancel_at_this_stage': KnownCode(
    'CANCEL-STAGE',
    'مش بنقدر نلغي الطلب في المرحلة دي. كلّم الفريق.',
    AppFailureKind.conflict,
  ),
  'cannot_reject_at_this_stage': KnownCode(
    'REJECT-STAGE',
    'مش بنقدر نرفض في المرحلة دي.',
    AppFailureKind.conflict,
  ),
  'contract_not_open': KnownCode(
    'CONTRACT',
    'العقد مش مفتوح للتوقيع دلوقتي.',
    AppFailureKind.conflict,
  ),
  'contract_not_found': KnownCode(
    'CONTRACT-404',
    'مش لاقيين العقد.',
    AppFailureKind.notFound,
  ),
  'err_no_contract': KnownCode(
    'CONTRACT-NONE',
    'مفيش عقد على الطلب ده لسه.',
    AppFailureKind.conflict,
  ),
  'err_stage_limit': KnownCode(
    'STAGE-LIMIT',
    'مش بنقدر ننقل للمرحلة دي دلوقتي.',
    AppFailureKind.conflict,
  ),

  // الصلاحيات
  'forbidden': KnownCode(
    'PERM',
    'مش مسموح لك بالإجراء ده.',
    AppFailureKind.permission,
  ),
  'not_allowed': KnownCode(
    'PERM',
    'مش مسموح لك بالإجراء ده.',
    AppFailureKind.permission,
  ),
  'not_owner': KnownCode(
    'OWNER',
    'الطلب ده مش بتاعك.',
    AppFailureKind.permission,
  ),
  'not_request_owner': KnownCode(
    'OWNER',
    'الطلب ده مش بتاعك.',
    AppFailureKind.permission,
  ),
  'not_your_request': KnownCode(
    'OWNER',
    'الطلب ده مش بتاعك.',
    AppFailureKind.permission,
  ),
  'not_staff': KnownCode(
    'STAFF',
    'الإجراء ده للفريق بس.',
    AppFailureKind.permission,
  ),
  'not_authenticated': KnownCode(
    'AUTH',
    'لازم تسجل دخول تاني.',
    AppFailureKind.auth,
  ),
  'forbidden_columns': KnownCode(
    'PERM',
    'مش مسموح لك بالإجراء ده.',
    AppFailureKind.permission,
  ),

  // حالة عامة
  'not_found': KnownCode(
    '404',
    'الحاجة دي مش موجودة.',
    AppFailureKind.notFound,
  ),
  'bad_status': KnownCode(
    'STATE',
    'الحالة اتغيرت. افتح الصفحة تاني.',
    AppFailureKind.conflict,
    retryable: true,
  ),
  'bad_transition': KnownCode(
    'STATE',
    'الخطوة دي مش متاحة في الحالة الحالية.',
    AppFailureKind.conflict,
  ),
  'bad_state': KnownCode(
    'STATE',
    'الحالة اتغيرت. افتح الصفحة تاني.',
    AppFailureKind.conflict,
    retryable: true,
  ),
  'bad_action': KnownCode(
    'ACTION',
    'الإجراء ده مش متاح دلوقتي.',
    AppFailureKind.validation,
  ),
  'bad_kind': KnownCode(
    'KIND',
    'نوع غير معروف. كلّم الفريق.',
    AppFailureKind.validation,
  ),
  'bad_method': KnownCode(
    'METHOD',
    'طريقة الدفع دي مش متاحة.',
    AppFailureKind.validation,
  ),
  'bad_stage': KnownCode(
    'STAGE',
    'المرحلة دي مش معروفة.',
    AppFailureKind.validation,
  ),
  'bad_path': KnownCode(
    'PATH',
    'المسار ده مش صحيح.',
    AppFailureKind.validation,
  ),
  'bad_position': KnownCode(
    'POSITION',
    'الموضع ده مش صحيح.',
    AppFailureKind.validation,
  ),
  'bad_rating': KnownCode(
    'RATING',
    'التقييم لازم يكون من ١ لـ ٥.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'bad_topic': KnownCode(
    'TOPIC',
    'الموضوع ده مش متاح.',
    AppFailureKind.validation,
  ),
  'bad_decision': KnownCode(
    'DECISION',
    'القرار ده مش متاح.',
    AppFailureKind.validation,
  ),
  'bad_deposit_percent': KnownCode(
    'DEPOSIT',
    'نسبة المقدم مش مظبوطة.',
    AppFailureKind.validation,
  ),
  'note_required': KnownCode(
    'NOTE',
    'لازم تكتب ملاحظة.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'body_required': KnownCode(
    'MSG-EMPTY',
    'لازم تكتب رسالة.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'empty_reply': KnownCode(
    'MSG-EMPTY',
    'لازم تكتب رد.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'authoriser_and_reason_required': KnownCode(
    'REASON',
    'لازم سبب وموافقة.',
    AppFailureKind.validation,
  ),
  'password_too_short': KnownCode(
    'PASS-SHORT',
    'كلمة السر قصيرة. خليها ٨ حروف على الأقل.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'open_orders': KnownCode(
    'OPEN-ORDERS',
    'فيه طلبات مفتوحة على الحساب ده.',
    AppFailureKind.conflict,
  ),
  'no_offer': KnownCode(
    'OFFER-NONE',
    'مفيش عرض على الطلب ده لسه.',
    AppFailureKind.conflict,
  ),
  'no_manager_review': KnownCode(
    'REVIEW-NONE',
    'مفيش مراجعة مدير مطلوبة.',
    AppFailureKind.conflict,
  ),
  'not_closed': KnownCode(
    'NOT-CLOSED',
    'الحاجة دي لسه مفتوحة.',
    AppFailureKind.conflict,
  ),

  // رسايل إنجليزي جاهزة من الداتابيز (مش أكواد، نصوص كاملة)
  'contract is frozen': KnownCode(
    'CONTRACT-FROZEN',
    'العقد مقفول بعد التوقيع. أي تعديل يبقى طلب تغيير.',
    AppFailureKind.conflict,
  ),
  'payment not found or already paid': KnownCode(
    'PAY-404',
    'الدفعة دي مش موجودة أو اتدفعت بالفعل.',
    AppFailureKind.notFound,
  ),
  'email already registered': KnownCode(
    'EMAIL-USED',
    'الإيميل ده مسجل عندنا بالفعل. سجّل دخول أو استخدم إيميل تاني.',
    AppFailureKind.conflict,
  ),
  'invalid role': KnownCode(
    'ROLE',
    'الدور ده مش معروف.',
    AppFailureKind.validation,
  ),
  'invalid method': KnownCode(
    'METHOD',
    'طريقة الدفع دي مش متاحة.',
    AppFailureKind.validation,
  ),
  'staff member not found': KnownCode(
    'STAFF-404',
    'مش لاقيين عضو الفريق ده.',
    AppFailureKind.notFound,
  ),
  'notifications are read-only except read_at': KnownCode(
    'NOTIF-READONLY',
    'الإشعارات للقراءة بس. المسموح تعليمها كمقروءة.',
    AppFailureKind.permission,
  ),
  'request status changes only through submit-request or staff functions':
      KnownCode(
        'REQ-STATUS',
        'حالة الطلب بتتغير من مسار الإرسال أو من الفريق بس.',
        AppFailureKind.permission,
      ),
  'approving colors requires approve_catalog': KnownCode(
    'CATALOG-PERM',
    'مش مسموح لك بالموافقة على الألوان. الإجراء ده لمسؤول الكتالوج.',
    AppFailureKind.permission,
  ),
  'changing approval_status requires approve_catalog': KnownCode(
    'CATALOG-PERM',
    'مش مسموح لك بتغيير حالة الاعتماد. الإجراء ده لمسؤول الكتالوج.',
    AppFailureKind.permission,
  ),
  'password must be at least 8 characters': KnownCode(
    'PASS-SHORT',
    'كلمة السر قصيرة. خليها ٨ حروف على الأقل.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'email, password (min 8) and valid role required': KnownCode(
    'ACCOUNT-FIELDS',
    'لازم إيميل وكلمة سر ٨ حروف على الأقل ودور صحيح.',
    AppFailureKind.validation,
    retryable: true,
  ),
  'forbidden: owner only': KnownCode(
    'OWNER',
    'الإجراء ده لصاحب الطلب بس.',
    AppFailureKind.permission,
  ),
};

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
      code: _defaultShort(AppFailureKind.offline),
      operation: operation,
      technical: technical,
    );
  } else if (error is TimeoutException) {
    return AppFailure(
      kind: AppFailureKind.timeout,
      message: _defaultMessage(AppFailureKind.timeout),
      code: _defaultShort(AppFailureKind.timeout),
      operation: operation,
      technical: technical,
    );
  } else if (error is HandshakeException) {
    return AppFailure(
      kind: AppFailureKind.offline,
      message: 'الاتصال مش آمن أو مقطوع. جرّب شبكة تانية.',
      code: 'NET',
      operation: operation,
      technical: technical,
    );
  } else if (error is FormatException) {
    return AppFailure(
      kind: AppFailureKind.validation,
      message: _defaultMessage(AppFailureKind.validation),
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
      code: 'CONF',
      operation: operation,
      technical: technical,
    );
  }
  if (pgCode == '23502' || pgCode == '23514' || pgCode == '22P02') {
    return AppFailure(
      kind: AppFailureKind.validation,
      message: _defaultMessage(AppFailureKind.validation),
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
      code: 'SRV',
      operation: operation,
      technical: technical,
      retryable: true,
    );
  }

  return AppFailure(
    kind: AppFailureKind.unknown,
    message: _defaultMessage(AppFailureKind.unknown),
    code: 'UNK',
    operation: operation,
    technical: technical,
  );
}
