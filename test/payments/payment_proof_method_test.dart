import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/payment_repository.dart';
import 'package:omran/presentation/features/payment/payment_proof_controller.dart';

/// الطريقة اللي العميل بيختارها على شاشة التحويل لازم توصل للـRPC،
/// وإلا الدفعة بتتسجل من غير طريقة والمراجع مش عارف العميل دفع بإيه.
class _FakePay implements PaymentRepository {
  String? method;
  String? reference;
  String? paymentId;
  bool called = false;

  @override
  Future<void> submitPaymentProof({
    required String paymentId,
    required String requestId,
    required Uint8List bytes,
    String? reference,
    String? method,
  }) async {
    called = true;
    this.paymentId = paymentId;
    this.reference = reference;
    this.method = method;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('الطريقة بتوصل من الكونترولر للريبو', () async {
    final fake = _FakePay();
    final container = ProviderContainer(
      overrides: [paymentRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);

    final failure = await container
        .read(paymentProofFlowProvider('r1').notifier)
        .submit(
          paymentId: 'p1',
          bytes: Uint8List.fromList([1, 2, 3]),
          reference: 'TRX-9',
          method: 'instapay',
        );

    expect(failure, isNull);
    expect(fake.called, isTrue);
    expect(fake.method, 'instapay');
    expect(fake.reference, 'TRX-9');
    expect(fake.paymentId, 'p1');
  });

  test('من غير اختيار طريقة، مفيش طريقة بتتبعت', () async {
    final fake = _FakePay();
    final container = ProviderContainer(
      overrides: [paymentRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);

    await container.read(paymentProofFlowProvider('r1').notifier).submit(
          paymentId: 'p1',
          bytes: Uint8List.fromList([1]),
        );

    expect(fake.method, isNull);
  });
}
