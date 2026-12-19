// اختبار صفوف دفعات العقد: الحديثة بتيجي من الداتابيز زي ما هي، والقديمة
// بتقرا الرصيد من العقد نفسه وما بتدّعيش إن المقدم مدفوع.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/journey/contract_payments.dart';

void main() {
  test('العقد الحديث: الصفوف زي ما الداتابيز بعتتها', () {
    final rows = contractPaymentRows(<String, dynamic>{
      'payments': <dynamic>[
        {'kind': 'deposit', 'amount_egp': 18600, 'state': 'due', 'due_now': true},
        {'kind': 'making', 'amount_egp': 24800, 'state': 'due', 'due_now': false},
      ],
    });
    expect(rows.length, 2);
    expect(rows.first['state'], 'due');
    expect(rows[1]['amount_egp'], 24800);
  });

  test('العقد القديم: الرصيد من balance_egp مش طرح في Dart', () {
    final rows = contractPaymentRows(<String, dynamic>{
      'total_egp': 62000,
      'deposit_egp': 18600,
      'balance_egp': 41000,
    });
    expect(rows.length, 2);
    expect(rows[0]['amount_egp'], 18600);
    expect(rows[0]['state'], 'unknown');
    expect(rows[1]['amount_egp'], 41000);
  });

  test('عقد قديم من غير balance_egp: الفرق بين الإجمالي والمقدم', () {
    final rows = contractPaymentRows(<String, dynamic>{
      'total_egp': 62000,
      'deposit_egp': 18600,
    });
    expect(rows[1]['amount_egp'], 43400);
  });
}
