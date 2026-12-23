// نص زرار «كمّل» في خطوة ملاحظات الصور: اللام بتدخل على اسم الخطوة الجاية
// صح، والاسم جاي من خطة الرحلة.
//
// شغّله بـ: flutter test test/request/next_step_label_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/new_request/order_steps.dart';

void main() {
  test('الخطوة اللي بعد ملاحظات الصور', () {
    expect(nextStepLabel('المكان'), 'كمّل للمكان');
  });

  test('باقي الخطوات', () {
    expect(nextStepLabel('ملاحظات الصور'), 'كمّل لملاحظات الصور');
    expect(nextStepLabel('الأسئلة'), 'كمّل للأسئلة');
    expect(nextStepLabel('المقاسات'), 'كمّل للمقاسات');
    expect(nextStepLabel('الأولويات والميزانية'), 'كمّل للأولويات والميزانية');
  });

  test('مفيش خطوة بعدها', () {
    expect(nextStepLabel(''), 'كمّل');
  });
}
