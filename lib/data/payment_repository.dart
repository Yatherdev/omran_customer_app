import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import '../core/error_log.dart';

/// Quotation & payment flow repository — thin wrappers over the
/// security-definer RPCs. The app never computes money or writes a status.
class PaymentRepository {
  PaymentRepository(this._client);

  final SupabaseClient _client;

  // ---- models ----------------------------------------------------------

  /// Full quote-document snapshot returned by get_quote.
  static QuoteSnapshot snapshotFromJson(Map<String, dynamic> j) {
    final items = <QuoteDocItem>[
      for (final i in (j['items'] as List?) ?? const [])
        QuoteDocItem(
          title: i['title'] as String? ?? '',
          spec: i['spec'] as String? ?? '',
          quantity: (i['quantity'] as num?)?.toInt() ?? 1,
          lineTotal: (i['line_total'] as num?)?.toDouble() ?? 0,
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
      subtotal: (j['subtotal'] as num?)?.toDouble() ?? 0,
      transport: (j['transport'] as num?)?.toDouble() ?? 0,
      installation: (j['installation'] as num?)?.toDouble() ?? 0,
      total: (j['total'] as num?)?.toDouble() ?? 0,
      items: items,
      payFirstPercent: (j['pay_first_percent'] as num?)?.toInt(),
      payMakingPercent: (j['pay_making_percent'] as num?)?.toInt(),
      payDeliveryPercent: (j['pay_delivery_percent'] as num?)?.toInt(),
      payFirstEgp: (j['pay_first_egp'] as num?)?.toDouble(),
      payMakingEgp: (j['pay_making_egp'] as num?)?.toDouble(),
      payDeliveryEgp: (j['pay_delivery_egp'] as num?)?.toDouble(),
      depositPercent: (j['deposit_percent'] as num?)?.toInt(),
      depositEgp: (j['deposit_egp'] as num?)?.toDouble(),
      balanceEgp: (j['balance_egp'] as num?)?.toDouble(),
      termsAr: j['terms_ar'] as String?,
      issuerName: j['issuer_name'] as String? ?? '',
      status: j['status'] as String? ?? '',
      versionStatus: j['version_status'] as String? ?? '',
    );
  }

  // ---- RPCs ------------------------------------------------------------

  Future<QuoteSnapshot> getQuote(String versionId) async {
    final res = await _client.rpc<dynamic>('get_quote', params: {'p_version_id': versionId});
    final j = Map<String, dynamic>.from(res as Map);
    // اسم الموظف اللي عمل العرض — العميل مش بيقرا بروفايل حد تاني.
    try {
      final issuer = await _client.rpc<dynamic>('get_quote_issuer', params: {
        'p_version_id': versionId,
      });
      j['issuer_name'] = issuer;
    } catch (e) {
      logError('payment_repository.getQuote', e);
      j['issuer_name'] = '';
    }
    return snapshotFromJson(j);
  }

  /// دفعات الطلب كلها — المبلغ والنسبة والحالة وسبب الرفض.
  /// الاستحقاق (`due_now`) جاي من الداتابيز، الواجهة مابتحسبهوش.
  Future<List<OrderPaymentRow>> fetchOrderPayments(String requestId) async {
    final res = await _client
        .rpc<dynamic>('get_order_payments', params: {'p_request_id': requestId});
    return [
      for (final row in (res as List? ?? const []))
        OrderPaymentRow.fromJson(Map<String, dynamic>.from(row as Map)),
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
        count: (m['count'] as num?)?.toInt() ?? 1,
        totalEgp: (m['total_egp'] as num?)?.toDouble() ?? 0,
      );
    }
    return out;
  }

  /// Public config allowlist (wallet number, address, percents...).
  /// Values may be TODO-OWNER placeholders; screens hide empty rows.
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
      params: {
        'p_version_id': versionId,
        'p_method': method,
        'p_terms': terms,
      },
    );
    final m = Map<String, dynamic>.from(res as Map);
    return SubmitOrderResult(
      orderId: m['order_id'] as String,
      paymentId: m['payment_id'] as String,
      deposit: (m['deposit'] as num).toDouble(),
      balance: m['balance'] == null ? null : (m['balance'] as num).toDouble(),
      method: m['method'] as String? ?? method,
      idempotent: m['idempotent'] as bool? ?? false,
    );
  }

  /// Upload proof bytes to payment-proofs, then register via RPC.
  /// Path convention: {uid}/{requestId}/{uuid}.jpg enforced by RLS + RPC.
  Future<void> submitPaymentProof({
    required String paymentId,
    required String requestId,
    required Uint8List bytes,
    String? reference,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('not signed in');
    final fileName = '${const Uuid().v4()}.jpg';
    final path = '$uid/$requestId/$fileName';
    await _client.storage.from('payment-proofs').uploadBinary(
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
      },
    );
  }

  /// Request a booking (visit / measurement / delivery / installation)
  /// with its own date and time. Staff confirm it afterwards.
  Future<String> requestBooking({
    required String requestId,
    required String kind,
    required DateTime date,
    required TimeOfDay time,
    String? note,
  }) async {
    final res = await _client.rpc<String>('request_booking', params: {
      'p_request_id': requestId,
      'p_kind': kind,
      'p_date': '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'p_time': '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      'p_note': note,
    });
    return res;
  }

  Future<void> cancelBooking(String bookingId) =>
      _client.rpc<void>('cancel_booking', params: {'p_booking_id': bookingId});

  /// Bookings for a request, newest first.
  Future<List<Map<String, dynamic>>> fetchBookings(String requestId) async {
    final rows = await _client
        .from('bookings')
        .select()
        .eq('request_id', requestId)
        .order('scheduled_at', ascending: false);
    return [for (final r in rows) Map<String, dynamic>.from(r)];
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
    final rows = await _client
        .from('order_payments')
        .select()
        .eq('request_id', requestId)
        .eq('kind', 'deposit')
        .maybeSingle();
    if (rows == null) return null;
    return OrderPayment.fromJson(rows);
  }

  /// السلوتس المتاحة في يوم لزيارة أو قياس، من إعدادات الورشة.
  Future<List<FreeSlot>> fetchFreeSlots(
    DateTime day, {
    String kind = 'visit',
  }) async {
    final rows = await _client.rpc<dynamic>(
      'get_free_booking_slots',
      params: {'p_date': _dayKey(day), 'p_kind': kind},
    );
    return [
      for (final r in rows as List)
        FreeSlot(
          startsAt: DateTime.parse((r as Map)['starts_at'] as String).toLocal(),
          booked: (r['booked'] as num?)?.toInt() ?? 0,
          capacity: (r['capacity'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  /// حجز سلوت زيارة أو قياس. الخادم بيتحقق إن السلوت مولّد وفاضي ومش ممتلئ.
  Future<String> bookSlot({
    required String requestId,
    required String kind,
    required DateTime startsAt,
  }) async {
    final res = await _client.rpc<dynamic>('book_slot', params: {
      'p_request_id': requestId,
      'p_kind': kind,
      'p_starts_at': startsAt.toUtc().toIso8601String(),
    });
    return res as String;
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

}

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(ref.watch(supabaseClientProvider)),
);

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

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
      (payFirstPercent ?? 0) + (payMakingPercent ?? 0) + (payDeliveryPercent ?? 0);

  bool get splitIsValid => hasSplit && splitTotal == 100;

  final int? depositPercent;
  final double? depositEgp;
  final double? balanceEgp;
  final String? termsAr;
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

  final String orderId;
  final String paymentId;
  final double deposit;
  final double? balance;
  final String method;
  final bool idempotent;
}

/// سلوت واحد في يوم: بدايته، وكم واحد حاجز فيه، وسعته.
class FreeSlot {
  const FreeSlot({
    required this.startsAt,
    required this.booked,
    required this.capacity,
  });

  final DateTime startsAt;
  final int booked;
  final int capacity;

  bool get isFull => booked >= capacity;
  int get remaining => capacity - booked;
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
        amountEgp: (j['amount_egp'] as num).toDouble(),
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
  final int? percent;
  final String state;
  final String? rejectReason;
  final bool dueNow;
  final String? dueAt;
  final String? paidAt;

  factory OrderPaymentRow.fromJson(Map<String, dynamic> j) => OrderPaymentRow(
        id: j['id'] as String? ?? '',
        kind: j['kind'] as String? ?? '',
        amountEgp: (j['amount_egp'] as num?)?.toDouble() ?? 0,
        percent: (j['percent'] as num?)?.toInt(),
        state: j['state'] as String? ?? 'due',
        rejectReason: (j['reject_reason'] as String?)?.trim(),
        dueNow: j['due_now'] == true,
        dueAt: j['due_at']?.toString(),
        paidAt: j['paid_at']?.toString(),
      );

  /// اسم الدفعة اللي العميل بيشوفه.
  String get titleAr => switch (kind) {
        'deposit' => 'الدفعة الأولى',
        'making' => 'دفعة التصنيع',
        'delivery' => 'دفعة التسليم',
        _ => 'دفعة',
      };

  String get subtitleAr => switch (kind) {
        'deposit' => 'عند الاعتماد',
        'making' => 'وقت التصنيع',
        'delivery' => 'عند التسليم',
        _ => '',
      };

  String get stateAr => switch (state) {
        'due' => 'مستحقة',
        'under_review' => 'بانتظار تأكيد الورشة',
        'paid' => 'مدفوعة',
        'rejected' => 'محتاج ترفع تاني',
        'cancelled' => 'ملغية',
        _ => '',
      };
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
