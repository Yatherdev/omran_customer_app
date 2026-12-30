// مبلغ مش مقروء في رد السيرفر: رسالة مفهومة للعميل، مش انهيار بعد الدفع.
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/core/app_failure.dart';
import 'package:omran/data/payment_repository.dart';

Map<String, dynamic> _orderJson(Object? deposit, {Object? balance}) =>
    <String, dynamic>{
      'order_id': 'ord-1',
      'payment_id': 'pay-1',
      'deposit': deposit,
      'balance': balance,
      'method': 'instapay',
      'idempotent': false,
    };

Map<String, dynamic> _paymentJson(Object? amount) => <String, dynamic>{
  'id': 'pay-1',
  'request_id': 'req-1',
  'kind': 'deposit',
  'amount_egp': amount,
  'method': 'instapay',
  'state': 'awaiting_proof',
};

void main() {
  group('رد submit_order', () {
    test('المبلغ موجود: بيتقرا عادي', () {
      final r = SubmitOrderResult.fromJson(
        _orderJson(19280.0, balance: 28920),
      );
      expect(r.deposit, 19280.0);
      expect(r.balance, 28920.0);
    });

    test('مفيش رصيد: بيبقى null من غير ما يقع', () {
      final r = SubmitOrderResult.fromJson(_orderJson(19280));
      expect(r.balance, isNull);
    });

    test('الدفعة مش موجودة: فشل مفهوم مش انهيار', () {
      Object? caught;
      try {
        SubmitOrderResult.fromJson(_orderJson(null));
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<AppFailure>());
      final failure = caught! as AppFailure;
      expect(failure.messageAr, contains('المبلغ'));
      expect(failure.retryable, isTrue);
      expect(failure.code, 'SRV');
      // ونفس اللي بيتعرض على الشاشة.
      expect(failureFrom(caught, operation: 'submit_order').message, contains('المبلغ'));
    });

    test('الدفعة نص مش رقم: نفس الفشل', () {
      expect(
        () => SubmitOrderResult.fromJson(_orderJson('مش رقم')),
        throwsA(isA<AppFailure>()),
      );
    });

    test('الرصيد موجود بس مش رقم: نفس الفشل', () {
      expect(
        () => SubmitOrderResult.fromJson(_orderJson(19280, balance: 'x')),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('صف الدفعة', () {
    test('المبلغ موجود: بيتقرا عادي', () {
      final p = OrderPayment.fromJson(_paymentJson(14460.0));
      expect(p.amountEgp, 14460.0);
    });

    test('المبلغ مش موجود: فشل مفهوم مش انهيار', () {
      expect(
        () => OrderPayment.fromJson(_paymentJson(null)),
        throwsA(
          isA<AppFailure>().having(
            (AppFailure f) => f.messageAr,
            'messageAr',
            contains('المبلغ'),
          ),
        ),
      );
    });
  });
}
