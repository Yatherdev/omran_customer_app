import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import 'payment_data.dart';

/// حالة رفع إثبات التحويل: شغل واحد في المرة.
class PaymentProofState {
  const PaymentProofState({this.busy = false});

  final bool busy;
}

/// رفع إثبات الدفع — مشترك بين شاشة إثبات الدفعة وشاشة التحويل،
/// عشان الاتنين ما يتكرروش نفس منطق الإرسال والإبطال.
class PaymentProofController
    extends AutoDisposeFamilyNotifier<PaymentProofState, String> {
  bool _disposed = false;

  @override
  PaymentProofState build(String requestId) {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const PaymentProofState();
  }

  /// [requestId] هو مفتاح الـfamily. بيرجّع الخطأ أو null عند النجاح —
  /// التنقّل بعد النجاح قرار الشاشة.
  Future<AppFailure?> submit({
    required String paymentId,
    required Uint8List bytes,
    String? reference,
    String? method,
  }) async {
    state = const PaymentProofState(busy: true);
    try {
      await ref.read(paymentRepositoryProvider).submitPaymentProof(
            paymentId: paymentId,
            requestId: arg,
            bytes: bytes,
            reference: reference,
            method: method,
          );
      ref.invalidate(depositPaymentProvider(arg));
      if (paymentId.isNotEmpty) {
        ref.invalidate(orderPaymentProvider(paymentId));
      }
      return null;
    } catch (e) {
      logError('payment_proof.submit', e);
      return failureFrom(e, operation: 'submit_payment_proof');
    } finally {
      // الشاشة قفلت قبل ما الرفع يخلص: مفيش حالة تتكتب.
      if (!_disposed) state = const PaymentProofState();
    }
  }
}

final paymentProofFlowProvider = NotifierProvider.autoDispose
    .family<PaymentProofController, PaymentProofState, String>(
  PaymentProofController.new,
);
