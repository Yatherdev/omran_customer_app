// اختبار موضع الدبوس: الحساب من مقاس الصورة الحقيقي، مش من رقم ثابت.
//
// شغّله بـ: flutter test test/ui/pin_math_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/pin_math.dart';

void main() {
  test('النص بيقع في نص الصورة على أي مقاس', () {
    expect(pinLeft(0.5, 300, 24), 138);
    expect(pinTop(0.5, 225, 24), 100.5);
    // نفس النسبة على شاشة أوسع: الموضع بيتحرك مع الصورة.
    expect(pinLeft(0.5, 412, 24), 194);
  });

  test('الحد الأقصى جوه الصورة', () {
    expect(pinLeft(1, 300, 24), 288);
    expect(pinTop(1, 225, 24), 213);
  });

  test('نسبة غلط أو NaN مبتطلعش الدبوس برة', () {
    expect(pinLeft(-2, 300, 24), -12);
    expect(pinLeft(9, 300, 24), 288);
    expect(pinTop(double.nan, 225, 24), -12);
  });
}
