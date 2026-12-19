import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';

/// قراءة واحدة لكل الصفحة المالية. مفيش أي حساب في الواجهة: كل رقم
/// جاي من get_my_finance.
class FinanceRepository {
  FinanceRepository(this._client);
  final SupabaseClient _client;

  Future<FinanceSnapshot> fetch() async {
    final res = await _client.rpc<dynamic>('get_my_finance');
    return FinanceSnapshot.fromJson(Map<String, dynamic>.from(res as Map));
  }
}

final financeRepositoryProvider = Provider<FinanceRepository>(
  (ref) => FinanceRepository(ref.watch(supabaseClientProvider)),
);

final financeProvider = FutureProvider<FinanceSnapshot>((ref) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(financeRepositoryProvider).fetch();
});

class FinanceSnapshot {
  const FinanceSnapshot({
    required this.contractedEgp,
    required this.paidEgp,
    required this.remainingEgp,
    required this.dueNowEgp,
    required this.dueNowCount,
    required this.requests,
    required this.recentPayments,
    required this.paymentsCount,
    required this.receiptsCount,
  });

  final double contractedEgp;
  final double paidEgp;
  final double remainingEgp;
  final double dueNowEgp;
  final int dueNowCount;
  final List<FinanceRequestRow> requests;
  final List<FinancePaymentRow> recentPayments;
  final int paymentsCount;
  final int receiptsCount;

  bool get isEmpty => requests.isEmpty;

  /// أول طلب عليه مستحق — زرار «ادفع» في كارت الملخص.
  FinanceRequestRow? get firstDue =>
      requests.where((r) => r.dueNowEgp > 0).firstOrNull;

  factory FinanceSnapshot.fromJson(Map<String, dynamic> json) {
    final totals = Map<String, dynamic>.from(
      (json['totals'] as Map?) ?? const <String, dynamic>{},
    );
    double n(Object? v) => (v as num?)?.toDouble() ?? 0;
    return FinanceSnapshot(
      contractedEgp: n(totals['contracted_egp']),
      paidEgp: n(totals['paid_egp']),
      remainingEgp: n(totals['remaining_egp']),
      dueNowEgp: n(totals['due_now_egp']),
      dueNowCount: (totals['due_now_count'] as num?)?.toInt() ?? 0,
      paymentsCount: (totals['payments_count'] as num?)?.toInt() ?? 0,
      receiptsCount: (totals['receipts_count'] as num?)?.toInt() ?? 0,
      requests: [
        for (final row in (json['requests'] as List? ?? const []))
          FinanceRequestRow.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
      recentPayments: [
        for (final row in (json['recent_payments'] as List? ?? const []))
          FinancePaymentRow.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
    );
  }
}

class FinanceRequestRow {
  const FinanceRequestRow({
    required this.requestId,
    required this.orderNumber,
    required this.status,
    required this.titleAr,
    required this.roomsCount,
    required this.totalEgp,
    required this.paidEgp,
    required this.remainingEgp,
    required this.dueNowEgp,
    required this.dueNowCount,
    required this.nextDueKind,
  });

  final String requestId;
  final String orderNumber;
  final String status;
  final String titleAr;
  final int roomsCount;
  final double totalEgp;
  final double paidEgp;
  final double remainingEgp;
  final double dueNowEgp;
  final int dueNowCount;
  final String? nextDueKind;

  bool get hasDue => dueNowEgp > 0;
  double get paidRatio => totalEgp <= 0 ? 0 : (paidEgp / totalEgp).clamp(0, 1);

  /// اسم القسم أو عدد الأوض.
  String get subtitle => roomsCount > 1 ? '$roomsCount أوض' : titleAr;

  factory FinanceRequestRow.fromJson(Map<String, dynamic> j) => FinanceRequestRow(
        requestId: j['request_id'] as String? ?? '',
        orderNumber: j['order_number'] as String? ?? '',
        status: j['status'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? 'طلب',
        roomsCount: (j['rooms_count'] as num?)?.toInt() ?? 0,
        totalEgp: (j['total_egp'] as num?)?.toDouble() ?? 0,
        paidEgp: (j['paid_egp'] as num?)?.toDouble() ?? 0,
        remainingEgp: (j['remaining_egp'] as num?)?.toDouble() ?? 0,
        dueNowEgp: (j['due_now_egp'] as num?)?.toDouble() ?? 0,
        dueNowCount: (j['due_now_count'] as num?)?.toInt() ?? 0,
        nextDueKind: j['next_due_kind'] as String?,
      );
}

class FinancePaymentRow {
  const FinancePaymentRow({
    required this.paymentId,
    required this.requestId,
    required this.orderNumber,
    required this.kind,
    required this.amountEgp,
    required this.paidAt,
    required this.hasReceipt,
    required this.receiptNo,
  });

  final String paymentId;
  final String requestId;
  final String orderNumber;
  final String kind;
  final double amountEgp;
  final String? paidAt;
  final bool hasReceipt;
  final String? receiptNo;

  String get titleAr => switch (kind) {
        'deposit' => 'الدفعة الأولى',
        'making' => 'دفعة التصنيع',
        'delivery' => 'دفعة التسليم',
        _ => 'دفعة',
      };

  factory FinancePaymentRow.fromJson(Map<String, dynamic> j) => FinancePaymentRow(
        paymentId: j['payment_id'] as String? ?? '',
        requestId: j['request_id'] as String? ?? '',
        orderNumber: j['order_number'] as String? ?? '',
        kind: j['kind'] as String? ?? '',
        amountEgp: (j['amount_egp'] as num?)?.toDouble() ?? 0,
        paidAt: j['paid_at'] as String?,
        hasReceipt: j['has_receipt'] == true,
        receiptNo: j['receipt_no'] as String?,
      );
}
