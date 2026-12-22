import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/formatters.dart';

export '../../../data/payment_repository.dart';
import '../../../data/payment_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../data/realtime_db_tick.dart';

/// مبلغ بأرقام عربية — كل مسار الفلوس بيمشي من هنا.
String egpText(num v) => formatEgp(v);

/// دفعات الطلب كلها بحالتها (مستحقة / بانتظار التأكيد / مدفوعة / مرفوضة).
final orderPaymentsProvider = FutureProvider.autoDispose
    .family<List<OrderPaymentRow>, String>((ref, requestId) {
      ref.watch(realtimeDbTickProvider);
      return ref.watch(paymentRepositoryProvider).fetchOrderPayments(requestId);
    });

/// إثباتات التحويل لكل دفعة، مفتاحها معرّف الدفعة والأحدث الأول.
/// بتقرا من `payment_proofs` اللي سياستها بتسمح لصاحب الطلب يقرا إثباتاته،
/// فمفيش دالة جديدة ولا تغيير في القاعدة.
final paymentProofsProvider = FutureProvider.autoDispose
    .family<Map<String, List<PaymentProofRow>>, String>((ref, requestId) async {
      ref.watch(realtimeDbTickProvider);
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
      ref.watch(realtimeDbTickProvider);
      return ref
          .watch(paymentRepositoryProvider)
          .fetchRequestRefunds(requestId);
    });

/// الطلبات اللي عليها دفعة مستحقة دلوقتي — لعلامة قايمة «طلباتي».
final myDuePaymentsProvider =
    FutureProvider.autoDispose<Map<String, DuePayment>>((ref) {
      ref.watch(realtimeDbTickProvider);
      return ref.watch(paymentRepositoryProvider).fetchMyDuePayments();
    });

final depositPaymentProvider = FutureProvider.autoDispose
    .family<OrderPayment?, String>((ref, requestId) {
      ref.watch(realtimeDbTickProvider);
      return ref
          .watch(paymentRepositoryProvider)
          .fetchDepositPayment(requestId);
    });

/// دفعة واحدة بمعرّفها — لشاشة تأكيد رفع الإثبات.
final orderPaymentProvider = FutureProvider.autoDispose
    .family<OrderPayment?, String>((ref, paymentId) {
      ref.watch(realtimeDbTickProvider);
      return ref.watch(paymentRepositoryProvider).fetchPayment(paymentId);
    });

/// رقم الطلب الحقيقي (requests.order_number) — بيتعرض على شاشة الإثبات.
final orderNumberProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  requestId,
) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(paymentRepositoryProvider).fetchOrderNumber(requestId);
});

final publicConfigProvider = FutureProvider<Map<String, dynamic>>((ref) {
  ref.watch(realtimeDbTickProvider);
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

class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.sheetBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}
