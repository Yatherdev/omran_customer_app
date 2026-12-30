// الدفع الجزئي: المقبوض، الباقي، والسيرفر القديم اللي مابيبعتش paid_egp.
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/data/payment_repository.dart';

Map<String, dynamic> _row({
  required String state,
  Object? paid,
  num amount = 10000,
}) => <String, dynamic>{
  'id': 'p1',
  'kind': 'deposit',
  'amount_egp': amount,
  if (paid != null) 'paid_egp': paid,
  'percent': 40,
  'state': state,
  'reject_reason': null,
  'due_now': state == 'due',
  'due_at': null,
  'paid_at': null,
};

void main() {
  test('دفع جزء: الباقي هو الفرق، والدفعة لسه مستحقة', () {
    final row = OrderPaymentRow.fromJson(_row(state: 'due', paid: 4000));
    expect(row.paidEgp, 4000);
    expect(row.remainingEgp, 6000);
    expect(row.isPartlyPaid, isTrue);
  });

  test('دفعة كاملة: مفيش باقي ومش جزئية', () {
    final row = OrderPaymentRow.fromJson(
      _row(state: 'paid', paid: 10000),
    );
    expect(row.remainingEgp, 0);
    expect(row.isPartlyPaid, isFalse);
  });

  test('دفعة لسه مادفعتش: الباقي هو المبلغ كله', () {
    final row = OrderPaymentRow.fromJson(_row(state: 'due', paid: 0));
    expect(row.remainingEgp, 10000);
    expect(row.isPartlyPaid, isFalse);
  });

  test('سيرفر قديم من غير paid_egp: المدفوعة بتتحسب كاملة', () {
    final row = OrderPaymentRow.fromJson(_row(state: 'paid'));
    expect(row.paidEgp, 10000);
    expect(row.remainingEgp, 0);
    expect(row.isPartlyPaid, isFalse);
  });

  test('سيرفر قديم من غير paid_egp: المستحقة صفر مدفوع', () {
    final row = OrderPaymentRow.fromJson(_row(state: 'due'));
    expect(row.paidEgp, 0);
    expect(row.remainingEgp, 10000);
  });
}
