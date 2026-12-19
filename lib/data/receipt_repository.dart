import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';

/// إيصال دفعة واحدة: كل البيانات جاية من get_payment_receipt.
class ReceiptRepository {
  ReceiptRepository(this._client);
  final SupabaseClient _client;

  Future<PaymentReceipt> fetch(String paymentId) async {
    final res = await _client.rpc<dynamic>(
      'get_payment_receipt',
      params: {'p_payment_id': paymentId},
    );
    return PaymentReceipt.fromJson(Map<String, dynamic>.from(res as Map));
  }
}

final receiptRepositoryProvider = Provider<ReceiptRepository>(
  (ref) => ReceiptRepository(ref.watch(supabaseClientProvider)),
);

final receiptProvider = FutureProvider.family<PaymentReceipt, String>(
  (ref, paymentId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(receiptRepositoryProvider).fetch(paymentId);
  },
);

class PaymentReceipt {
  const PaymentReceipt({
    required this.receiptNo,
    required this.issuedAt,
    required this.paidAt,
    required this.amountEgp,
    required this.method,
    required this.kind,
    required this.orderNumber,
    required this.customerName,
    required this.customerPhone,
    required this.orderTotalEgp,
    required this.orderPaidEgp,
    required this.orderRemainingEgp,
    required this.companyName,
    required this.companyAddress,
    required this.companyPhone,
  });

  final String receiptNo;
  final String? issuedAt;
  final String? paidAt;
  final double amountEgp;
  final String? method;
  final String kind;
  final String orderNumber;
  final String customerName;
  final String customerPhone;
  final double orderTotalEgp;
  final double orderPaidEgp;
  final double orderRemainingEgp;
  final String companyName;
  final String companyAddress;
  final String companyPhone;

  String get kindAr => switch (kind) {
        'deposit' => 'الدفعة الأولى',
        'making' => 'دفعة التصنيع',
        'delivery' => 'دفعة التسليم',
        _ => 'دفعة',
      };

  String get methodAr => switch (method) {
        'vodafone_cash' => 'فودافون كاش',
        'instapay' => 'إنستاباي',
        'cash_at_workshop' => 'كاش في الورشة',
        _ => '—',
      };

  factory PaymentReceipt.fromJson(Map<String, dynamic> j) {
    final company = Map<String, dynamic>.from(
      (j['company'] as Map?) ?? const <String, dynamic>{},
    );
    double n(Object? v) => (v as num?)?.toDouble() ?? 0;
    return PaymentReceipt(
      receiptNo: j['receipt_no'] as String? ?? '',
      issuedAt: j['issued_at'] as String?,
      paidAt: j['paid_at'] as String?,
      amountEgp: n(j['amount_egp']),
      method: j['method'] as String?,
      kind: j['kind'] as String? ?? '',
      orderNumber: j['order_number'] as String? ?? '',
      customerName: j['customer_name'] as String? ?? '',
      customerPhone: j['customer_phone'] as String? ?? '',
      orderTotalEgp: n(j['order_total_egp']),
      orderPaidEgp: n(j['order_paid_egp']),
      orderRemainingEgp: n(j['order_remaining_egp']),
      companyName: company['name'] as String? ?? 'عمران للأثاث والتصنيع',
      companyAddress: company['address'] as String? ?? '',
      companyPhone: company['phone'] as String? ?? '',
    );
  }
}
