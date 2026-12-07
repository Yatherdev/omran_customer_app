import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';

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
      depositPercent: (j['deposit_percent'] as num?)?.toInt(),
      depositEgp: (j['deposit_egp'] as num?)?.toDouble(),
      balanceEgp: (j['balance_egp'] as num?)?.toDouble(),
      termsAr: j['terms_ar'] as String?,
      status: j['status'] as String? ?? '',
      versionStatus: j['version_status'] as String? ?? '',
    );
  }

  // ---- RPCs ------------------------------------------------------------

  Future<QuoteSnapshot> getQuote(String versionId) async {
    final res = await _client.rpc<dynamic>('get_quote', params: {'p_version_id': versionId});
    return snapshotFromJson(Map<String, dynamic>.from(res as Map));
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
      return s.startsWith('TODO-OWNER') ? s : s;
    }

    return {
      'vodafone_number': val('payment_vodafone_number'),
      'instapay_address': val('payment_instapay_address'),
      'workshop_address': val('payment_workshop_address_ar'),
      'workshop_hours': val('payment_workshop_hours_ar'),
      'deposit_percent': val('payment_deposit_percent'),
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
  }) async {
    final res = await _client.rpc<dynamic>(
      'submit_order',
      params: {
        'p_version_id': versionId,
        'p_method': method,
        'p_terms': true,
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

  /// Available visit slots for one day (YYYY-MM-DD).
  Future<List<VisitSlot>> getVisitSlots(String date) async {
    final res = await _client.rpc<dynamic>('get_visit_slots', params: {'p_date': date});
    return [
      for (final s in (res as List))
        VisitSlot(
          start: DateTime.parse(s['start'] as String).toLocal(),
          end: DateTime.parse(s['end'] as String).toLocal(),
          available: s['available'] as bool? ?? false,
        ),
    ];
  }

  Future<VisitBooking> bookVisit({
    required String paymentId,
    required DateTime slotStart,
  }) async {
    final res = await _client.rpc<dynamic>(
      'book_workshop_visit',
      params: {
        'p_payment_id': paymentId,
        'p_slot_start': slotStart.toUtc().toIso8601String(),
      },
    );
    final m = Map<String, dynamic>.from(res as Map);
    return VisitBooking(
      visitId: m['visit_id'] as String,
      code: m['code'] as String,
      slotStart: DateTime.parse(m['slot_start'] as String).toLocal(),
      slotEnd: DateTime.parse(m['slot_end'] as String).toLocal(),
    );
  }

  Future<void> cancelVisit(String bookingId) async {
    await _client.rpc<dynamic>(
      'cancel_workshop_visit',
      params: {'p_booking_id': bookingId},
    );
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

  /// Latest visit booking for a request.
  Future<Map<String, dynamic>?> fetchLatestVisit(String requestId) async {
    return _client
        .from('bookings')
        .select()
        .eq('request_id', requestId)
        .eq('kind', 'workshop_visit')
        .order('scheduled_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }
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
    required this.depositPercent,
    required this.depositEgp,
    required this.balanceEgp,
    required this.termsAr,
    required this.status,
    required this.versionStatus,
  });

  final String offerId;
  final String requestId;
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
  final int? depositPercent;
  final double? depositEgp;
  final double? balanceEgp;
  final String? termsAr;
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

class VisitSlot {
  const VisitSlot({
    required this.start,
    required this.end,
    required this.available,
  });

  final DateTime start;
  final DateTime end;
  final bool available;
}

class VisitBooking {
  const VisitBooking({
    required this.visitId,
    required this.code,
    required this.slotStart,
    required this.slotEnd,
  });

  final String visitId;
  final String code;
  final DateTime slotStart;
  final DateTime slotEnd;
}
