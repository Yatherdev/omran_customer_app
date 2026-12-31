import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';
import '../core/app_failure.dart';
import '../core/payment_names.dart';
import '../core/json_num.dart';

/// طرق الدفع اللي بتحويل: إثبات التحويل جزء من الدفعة، فالعميل مايعدّيش
/// الخطوة اللي بعدها من غير ما يرفعه. طريقة بتتضاف أو تتشال من السطر ده.
const Set<String> kTransferMethods = <String>{'vodafone_cash', 'instapay'};

/// Quotation & payment flow repository — thin wrappers over the
/// security-definer RPCs. The app never computes money or writes a status.
class PaymentRepository {
  PaymentRepository(this._client);

  final SupabaseClient _client;

  /// مبلغ جاي من رد السيرفر. مش موجود أو مش رقم = فشل مفهوم بيتعرض للعميل،
  /// مش `!` بينفجر بعد ما الدفع خلص. صفر أو رقم مخترع أسوأ من الرسالة دي.
  static double amountOrFail(Object? raw, String field) {
    final double? value = asDoubleOrNull(raw);
    if (value == null) throw amountUnreadable(field);
    return value;
  }

  /// الفشل اللي بيتعرض لما مبلغ في رد السيرفر مش مقروء.
  static AppFailure amountUnreadable(String field) => AppFailure(
    kind: AppFailureKind.server,
    message: 'مش قادرين نقرأ المبلغ من السيرفر — جرّب تاني.',
    messageEn: "We couldn't read the amount from the server. Please try again.",
    code: 'SRV',
    operation: 'read_amount',
    technical: 'unreadable amount: $field',
    retryable: true,
  );

  // models

  /// Full quote-document snapshot returned by get_quote.
  static QuoteSnapshot snapshotFromJson(Map<String, dynamic> j) {
    final items = <QuoteDocItem>[
      for (final i in (j['items'] as List?) ?? const [])
        QuoteDocItem(
          title: i['title'] as String? ?? '',
          spec: i['spec'] as String? ?? '',
          quantity: asInt(i['quantity'], 1),
          lineTotal: asDouble(i['line_total'], 0),
        ),
    ];
    return QuoteSnapshot(
      offerId: j['offer_id'] as String,
      requestId: j['request_id'] as String? ?? '',
      orderNumber: j['order_number'] as String? ?? '',
      offerNumber: j['offer_number'] as String? ?? '',
      issuedAt: DateTime.tryParse(j['issued_at'] as String? ?? ''),
      validUntil: j['valid_until'] as String?,
      expired: j['expired'] as bool? ?? false,
      clientName: j['client_name'] as String? ?? '',
      clientPhone: j['client_phone'] as String? ?? '',
      category: j['category'] as String? ?? '',
      subtotal: asDouble(j['subtotal'], 0),
      transport: asDouble(j['transport'], 0),
      installation: asDouble(j['installation'], 0),
      total: asDouble(j['total'], 0),
      items: items,
      payFirstPercent: asIntOrNull(j['pay_first_percent']),
      payMakingPercent: asIntOrNull(j['pay_making_percent']),
      payDeliveryPercent: asIntOrNull(j['pay_delivery_percent']),
      payFirstEgp: asDoubleOrNull(j['pay_first_egp']),
      payMakingEgp: asDoubleOrNull(j['pay_making_egp']),
      payDeliveryEgp: asDoubleOrNull(j['pay_delivery_egp']),
      depositPercent: asIntOrNull(j['deposit_percent']),
      depositEgp: asDoubleOrNull(j['deposit_egp']),
      balanceEgp: asDoubleOrNull(j['balance_egp']),
      termsAr: j['terms_ar'] as String?,
      termsEn: j['terms_en'] as String?,
      issuerName: j['issuer_name'] as String? ?? '',
      status: j['status'] as String? ?? '',
      versionStatus: j['version_status'] as String? ?? '',
    );
  }

  // RPCs

  /// دفعات الطلب كلها — المبلغ والنسبة والحالة وسبب الرفض.
  /// الاستحقاق (`due_now`) جاي من الداتابيز، الواجهة مابتحسبهوش.
  Future<List<OrderPaymentRow>> fetchOrderPayments(String requestId) async {
    final res = await _client.rpc<dynamic>(
      'get_order_payments',
      params: {'p_request_id': requestId},
    );
    return [
      for (final row in (res as List? ?? const []))
        OrderPaymentRow.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  /// الاستردادات اللي على الطلب: المبلغ والسبب، الأحدث الأول.
  Future<List<OrderRefundRow>> fetchRequestRefunds(String requestId) async {
    final res = await _client.rpc<dynamic>(
      'get_request_refunds',
      params: {'p_request_id': requestId},
    );
    return [
      for (final row in (res as List? ?? const []))
        OrderRefundRow.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  /// الطلبات اللي عليها دفعة مستحقة دلوقتي — لعلامة قايمة «طلباتي».
  Future<Map<String, DuePayment>> fetchMyDuePayments() async {
    final res = await _client.rpc<dynamic>('my_due_payments');
    final out = <String, DuePayment>{};
    for (final row in (res as List? ?? const [])) {
      final m = Map<String, dynamic>.from(row as Map);
      final id = m['request_id'] as String? ?? '';
      if (id.isEmpty) continue;
      out[id] = DuePayment(
        requestId: id,
        count: asInt(m['count'], 1),
        totalEgp: asDouble(m['total_egp'], 0),
      );
    }
    return out;
  }

  /// Public config allowlist (wallet number, address, percents...).
  /// Values may be owner placeholders; screens hide empty rows.
  Future<Map<String, dynamic>> getPublicConfig() async {
    final res = await _client.rpc<dynamic>('get_public_config');
    final map = Map<String, dynamic>.from(res as Map);
    String? val(String k) {
      final v = map[k];
      if (v == null) return null;
      final s = v is String ? v : v.toString();
      // Placeholders never reach the customer: treat them as "not set".
      return s.startsWith('TODO-OWNER') ? null : s;
    }

    return {
      'vodafone_number': val('payment_vodafone_number'),
      'instapay_address': val('payment_instapay_address'),
      'workshop_address': val('payment_workshop_address_ar'),
      'workshop_hours': val('payment_workshop_hours_ar'),
      'proof_hold_hours': val('payment_proof_hold_hours'),
      'slot_minutes': val('payment_visit_slot_minutes'),
      'terms_ar': val('quote_terms_ar'),
      'instructions': val('payment_instructions_ar'),
      'whatsapp': val('payment_support_whatsapp'),
      'valid_days': val('quote_valid_days'),
    };
  }

  /// S2 primary action. Returns order/payment ids + amounts.
  Future<SubmitOrderResult> submitOrder({
    required String versionId,
    required String method,
    required bool terms,
  }) async {
    final res = await _client.rpc<dynamic>(
      'submit_order',
      params: {'p_version_id': versionId, 'p_method': method, 'p_terms': terms},
    );
    final m = Map<String, dynamic>.from(res as Map);
    return SubmitOrderResult.fromJson(m, fallbackMethod: method);
  }

  /// Upload proof bytes to payment-proofs, then register via RPC.
  /// Path convention: {uid}/{requestId}/{uuid}.jpg enforced by RLS + RPC.
  Future<void> submitPaymentProof({
    required String paymentId,
    required String requestId,
    required Uint8List bytes,
    String? reference,
    String? method,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('not signed in');
    final fileName = '${const Uuid().v4()}.jpg';
    final path = '$uid/$requestId/$fileName';
    await _client.storage
        .from('payment-proofs')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    await _client.rpc<dynamic>(
      'submit_payment_proof',
      params: {
        'p_payment_id': paymentId,
        'p_storage_path': path,
        'p_reference': reference,
        // الطريقة اللي العميل اختارها على شاشته. من غيرها القيمة
        // المخزّنة على الدفعة تفضل زي ما هي.
        if (method != null) 'p_method': method,
      },
    );
  }

  /// إثباتات التحويل اللي العميل رفعها على دفعات الطلب — الرقم المرجعي
  /// والصورة وحالة كل إثبات. القراءة محمية بسياسة المالك على
  /// `payment_proofs`، فبترجع إثباتات العميل بس.
  Future<List<PaymentProofRow>> fetchPaymentProofs(
    List<String> paymentIds,
  ) async {
    if (paymentIds.isEmpty) return const [];
    final rows = await _client
        .from('payment_proofs')
        .select(
          'id, payment_id, storage_path, reference, state, reject_reason, created_at',
        )
        .inFilter('payment_id', paymentIds)
        .order('created_at', ascending: false);
    return [for (final r in rows) PaymentProofRow.fromJson(r)];
  }

  /// لينك موقّع لصورة الإثبات — البكت خاص، فالصورة مش بتتقرا غير بلينك
  /// مؤقت بيتم تجديده مع كل فتحة.
  Future<String> signedProofUrl(
    String storagePath, {
    int seconds = 3600,
  }) async {
    if (storagePath.isEmpty) return '';
    return _client.storage
        .from('payment-proofs')
        .createSignedUrl(storagePath, seconds);
  }

  /// دفعة واحدة بمعرّفها — شاشة «تم رفع التحويل» بتعرض الدفعة اللي
  /// العميل رفع إثباتها (مقدم / تصنيع / تسليم)، مش المقدم دايماً.
  Future<OrderPayment?> fetchPayment(String paymentId) async {
    if (paymentId.isEmpty) return null;
    final row = await _client
        .from('order_payments')
        .select()
        .eq('id', paymentId)
        .maybeSingle();
    return row == null ? null : OrderPayment.fromJson(row);
  }

  /// رقم الطلب اللي العميل بيشوفه (requests.order_number) — مش الـUUID.
  Future<String> fetchOrderNumber(String requestId) async {
    final row = await _client
        .from('requests')
        .select('order_number')
        .eq('id', requestId)
        .maybeSingle();
    final v = row?['order_number'];
    return v is String ? v : '';
  }

  /// Latest payment row for a request (deposit obligation).
  Future<OrderPayment?> fetchDepositPayment(String requestId) async {
    // العربون بيتكرر مع كل نسخة عرض (القيد الفريد على request_id + version_id
    // + kind)، فبناخد أحدث عربون بدل maybeSingle اللي بيرمي على أكتر من صف.
    final rows = await _client
        .from('order_payments')
        .select()
        .eq('request_id', requestId)
        .eq('kind', 'deposit')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (rows == null) return null;
    return OrderPayment.fromJson(rows);
  }
}

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(ref.watch(supabaseClientProvider)),
);

class QuoteDocItem {
  const QuoteDocItem({
    required this.title,
    required this.spec,
    required this.quantity,
    required this.lineTotal,
  });

  final String title;
  final String spec;
  final int quantity;
  final double lineTotal;
}

class QuoteSnapshot {
  const QuoteSnapshot({
    required this.offerId,
    required this.requestId,
    required this.orderNumber,
    required this.offerNumber,
    required this.issuedAt,
    required this.validUntil,
    required this.expired,
    required this.clientName,
    required this.clientPhone,
    required this.category,
    required this.subtotal,
    required this.transport,
    required this.installation,
    required this.total,
    required this.items,
    this.payFirstPercent,
    this.payMakingPercent,
    this.payDeliveryPercent,
    this.payFirstEgp,
    this.payMakingEgp,
    this.payDeliveryEgp,
    required this.depositPercent,
    required this.depositEgp,
    required this.balanceEgp,
    required this.termsAr,
    this.termsEn,
    this.issuerName = '',
    required this.status,
    required this.versionStatus,
  });

  final String offerId;
  final String requestId;
  final String orderNumber;
  final String offerNumber;
  final DateTime? issuedAt;
  final String? validUntil;
  final bool expired;
  final String clientName;
  final String clientPhone;
  final String category;
  final double subtotal;
  final double transport;
  final double installation;
  final double total;
  final List<QuoteDocItem> items;

  /// الدفعات التلاتة زي ما الموظف كتبها في العرض. null = لسه متكتبتش.
  final int? payFirstPercent;
  final int? payMakingPercent;
  final int? payDeliveryPercent;
  final double? payFirstEgp;
  final double? payMakingEgp;
  final double? payDeliveryEgp;

  /// العرض متقسم تلات دفعات؟
  bool get hasSplit =>
      payFirstPercent != null &&
      payMakingPercent != null &&
      payDeliveryPercent != null;

  /// مجموع النسب — لازم ١٠٠.
  int get splitTotal =>
      (payFirstPercent ?? 0) +
      (payMakingPercent ?? 0) +
      (payDeliveryPercent ?? 0);

  bool get splitIsValid => hasSplit && splitTotal == 100;

  final int? depositPercent;
  final double? depositEgp;
  final double? balanceEgp;
  final String? termsAr;

  /// الشروط بالإنجليزي لو الورشة كتبتها. null = لسه متكتبتش.
  final String? termsEn;

  /// نص الشروط بلغة العميل: الإنجليزي لو موجود، وإلا العربي زي ما هو.
  String? termsFor({required bool isArabic}) {
    final en = termsEn?.trim();
    if (!isArabic && en != null && en.isNotEmpty) return en;
    final ar = termsAr?.trim();
    return (ar == null || ar.isEmpty) ? null : ar;
  }
  final String issuerName;
  final String status;
  final String versionStatus;

  bool get hasLineItems => items.isNotEmpty;
  bool get hasDeposit => depositEgp != null && depositPercent != null;
}

class SubmitOrderResult {
  const SubmitOrderResult({
    required this.orderId,
    required this.paymentId,
    required this.deposit,
    required this.balance,
    required this.method,
    required this.idempotent,
  });

  /// بيقرا رد submit_order. المبالغ بتتقرا بأمان: العميل هنا لسه دافع وضاغط
  /// تأكيد، فمبلغ مش مقروء لازم يبقى رسالة مفهومة، مش انهيار في وشه.
  factory SubmitOrderResult.fromJson(
    Map<String, dynamic> m, {
    String fallbackMethod = '',
  }) {
    final Object? rawBalance = m['balance'];
    return SubmitOrderResult(
      orderId: m['order_id'] as String,
      paymentId: m['payment_id'] as String,
      deposit: PaymentRepository.amountOrFail(m['deposit'], 'deposit'),
      balance: rawBalance == null
          ? null
          : PaymentRepository.amountOrFail(rawBalance, 'balance'),
      method: m['method'] as String? ?? fallbackMethod,
      idempotent: m['idempotent'] as bool? ?? false,
    );
  }

  final String orderId;
  final String paymentId;
  final double deposit;
  final double? balance;
  final String method;
  final bool idempotent;
}

class OrderPayment {
  const OrderPayment({
    required this.id,
    required this.requestId,
    required this.kind,
    required this.amountEgp,
    required this.method,
    required this.state,
  });

  final String id;
  final String requestId;
  final String kind;
  final double amountEgp;
  final String? method;
  final String state;

  factory OrderPayment.fromJson(Map<String, dynamic> j) => OrderPayment(
    id: j['id'] as String,
    requestId: j['request_id'] as String,
    kind: j['kind'] as String,
    amountEgp: PaymentRepository.amountOrFail(j['amount_egp'], 'amount_egp'),
    method: j['method'] as String?,
    state: j['state'] as String,
  );
}

/// دفعة واحدة من دفعات الطلب: المبلغ، النسبة، والحالة اللي الداتابيز بتحسبها.
class OrderPaymentRow {
  const OrderPaymentRow({
    required this.id,
    required this.kind,
    required this.amountEgp,
    this.paidEgp = 0,
    required this.percent,
    required this.state,
    required this.rejectReason,
    required this.dueNow,
    required this.dueAt,
    required this.paidAt,
  });

  final String id;
  final String kind;
  final double amountEgp;

  /// المقبوض على الدفعة. أقل من [amountEgp] = دفع جزئي، والدفعة لسه مستحقة
  /// بالباقي.
  final double paidEgp;
  final int? percent;

  /// الباقي على الدفعة بعد اللي اتقبض.
  double get remainingEgp =>
      (amountEgp - paidEgp).clamp(0, amountEgp).toDouble();

  /// دفع جزء ومش باقي كله: العميل لازم يشوف الباقي عليه.
  bool get isPartlyPaid => paidEgp > 0 && paidEgp < amountEgp;
  final String state;
  final String? rejectReason;
  final bool dueNow;
  final String? dueAt;
  final String? paidAt;

  factory OrderPaymentRow.fromJson(Map<String, dynamic> j) => OrderPaymentRow(
    id: j['id'] as String? ?? '',
    kind: j['kind'] as String? ?? '',
    amountEgp: asDouble(j['amount_egp'], 0),
    // سيرفر قديم من غير paid_egp: المدفوعة بتتحسب كاملة، والمستحقة صفر.
    paidEgp: asDoubleOrNull(j['paid_egp']) ??
        ((j['state'] as String? ?? '') == 'paid'
            ? asDouble(j['amount_egp'], 0)
            : 0),
    percent: asIntOrNull(j['percent']),
    state: j['state'] as String? ?? 'due',
    rejectReason: (j['reject_reason'] as String?)?.trim(),
    dueNow: j['due_now'] == true,
    dueAt: j['due_at']?.toString(),
    paidAt: j['paid_at']?.toString(),
  );

  /// اسم الدفعة اللي العميل بيشوفه، من المكان الواحد في `payment_names`.
  String get titleAr => paymentKindTitle(kind);

  String get subtitleAr => paymentKindStage(kind);

  String get stateAr => switch (state) {
    'due' => 'مستحقة',
    'under_review' => 'بانتظار تأكيد الورشة',
    'paid' => 'مدفوعة',
    'rejected' => 'محتاج ترفع تاني',
    'cancelled' => 'ملغية',
    _ => '',
  };
}

/// إثبات تحويل واحد على دفعة: الصورة، الرقم المرجعي اللي العميل كتبه،
/// وحالة الإثبات عند الورشة.
class PaymentProofRow {
  const PaymentProofRow({
    required this.id,
    required this.paymentId,
    required this.storagePath,
    required this.reference,
    required this.state,
    required this.rejectReason,
    required this.createdAt,
  });

  final String id;
  final String paymentId;
  final String storagePath;

  /// الرقم اللي العميل كتبه من تطبيق البنك/المحفظة. فاضي = مكتبهوش.
  final String reference;
  final String state;
  final String rejectReason;
  final String? createdAt;

  factory PaymentProofRow.fromJson(Map<String, dynamic> j) => PaymentProofRow(
    id: j['id'] as String? ?? '',
    paymentId: j['payment_id'] as String? ?? '',
    storagePath: j['storage_path'] as String? ?? '',
    reference: (j['reference'] as String? ?? '').trim(),
    state: j['state'] as String? ?? 'under_review',
    rejectReason: (j['reject_reason'] as String? ?? '').trim(),
    createdAt: j['created_at']?.toString(),
  );

  bool get hasReference => reference.isNotEmpty;
  bool get hasImage => storagePath.isNotEmpty;

  String get stateAr => switch (state) {
    'under_review' => 'بانتظار تأكيد الورشة',
    'approved' => 'مقبول',
    'rejected' => 'مرفوض',
    _ => '',
  };
}

/// استرداد على دفعة: المبلغ والسبب والتاريخ. العميل بيشوفه في شاشة الدفعات.
class OrderRefundRow {
  const OrderRefundRow({
    required this.id,
    required this.paymentKind,
    required this.amountEgp,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String paymentKind;
  final double amountEgp;
  final String reason;
  final String? createdAt;

  factory OrderRefundRow.fromJson(Map<String, dynamic> j) => OrderRefundRow(
    id: j['id'] as String? ?? '',
    paymentKind: j['payment_kind'] as String? ?? '',
    amountEgp: asDouble(j['amount_egp'], 0),
    reason: j['reason'] as String? ?? '',
    createdAt: j['created_at']?.toString(),
  );

  /// اسم الدفعة اللي الاسترداد عليها، بنفس أسماء الدفعات.
  String get paymentTitleAr => paymentKindTitle(paymentKind);
}

/// إجمالي المستحق على طلب واحد — لعلامة قايمة «طلباتي».
class DuePayment {
  const DuePayment({
    required this.requestId,
    required this.count,
    required this.totalEgp,
  });

  final String requestId;
  final int count;
  final double totalEgp;
}

/// دفعات الطلب كلها بحالتها (مستحقة / بانتظار التأكيد / مدفوعة / مرفوضة).
final orderPaymentsProvider = FutureProvider.autoDispose
    .family<List<OrderPaymentRow>, String>((ref, requestId) {
            ref.watch(realtimeTickProvider(DbTickKind.money));
      return ref.watch(paymentRepositoryProvider).fetchOrderPayments(requestId);
    });

/// إثباتات التحويل لكل دفعة، مفتاحها معرّف الدفعة والأحدث الأول.
/// بتقرا من `payment_proofs` اللي سياستها بتسمح لصاحب الطلب يقرا إثباتاته،
/// فمفيش دالة جديدة ولا تغيير في القاعدة.
final paymentProofsProvider = FutureProvider.autoDispose
    .family<Map<String, List<PaymentProofRow>>, String>((ref, requestId) async {
            ref.watch(realtimeTickProvider(DbTickKind.money));
      final payments = await ref.watch(orderPaymentsProvider(requestId).future);
      final proofs = await ref
          .watch(paymentRepositoryProvider)
          .fetchPaymentProofs(<String>[for (final p in payments) p.id]);
      final byPayment = <String, List<PaymentProofRow>>{};
      for (final proof in proofs) {
        byPayment
            .putIfAbsent(proof.paymentId, () => <PaymentProofRow>[])
            .add(proof);
      }
      return byPayment;
    });

/// استردادات الطلب — بتظهر تحت الدفعات في شاشة «الدفعات».
final requestRefundsProvider = FutureProvider.autoDispose
    .family<List<OrderRefundRow>, String>((ref, requestId) {
            ref.watch(realtimeTickProvider(DbTickKind.money));
      return ref
          .watch(paymentRepositoryProvider)
          .fetchRequestRefunds(requestId);
    });

/// الطلبات اللي عليها دفعة مستحقة دلوقتي — لعلامة قايمة «طلباتي».
final myDuePaymentsProvider =
    FutureProvider.autoDispose<Map<String, DuePayment>>((ref) {
            ref.watch(realtimeTickProvider(DbTickKind.money));
      return ref.watch(paymentRepositoryProvider).fetchMyDuePayments();
    });

final depositPaymentProvider = FutureProvider.autoDispose
    .family<OrderPayment?, String>((ref, requestId) {
            ref.watch(realtimeTickProvider(DbTickKind.money));
      return ref
          .watch(paymentRepositoryProvider)
          .fetchDepositPayment(requestId);
    });

/// دفعة واحدة بمعرّفها — لشاشة تأكيد رفع الإثبات.
final orderPaymentProvider = FutureProvider.autoDispose
    .family<OrderPayment?, String>((ref, paymentId) {
            ref.watch(realtimeTickProvider(DbTickKind.money));
      return ref.watch(paymentRepositoryProvider).fetchPayment(paymentId);
    });

/// رقم الطلب الحقيقي (requests.order_number) — بيتعرض على شاشة الإثبات.
final orderNumberProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  requestId,
) {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  return ref.watch(paymentRepositoryProvider).fetchOrderNumber(requestId);
});

final publicConfigProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
    ref.watch(realtimeTickProvider(DbTickKind.config));
  return ref.watch(paymentRepositoryProvider).getPublicConfig();
});

String configValue(Map<String, dynamic>? c, String k) {
  final v = c?[k];
  if (v == null) return '';
  final s = v.toString();
  return s.startsWith('TODO-OWNER') ? '' : s;
}

/// زي configValue، بس بيرجّع القيمة الحقيقية لو الconfig فاضي أو placeholder.
String configValueOr(Map<String, dynamic>? c, String k, String fallback) {
  final v = configValue(c, k);
  return v.isEmpty ? fallback : v;
}

