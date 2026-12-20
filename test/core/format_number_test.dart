// اختبار تجميع الأرقام: الإشارة السالبة مش رقم، فمابتاخدش فاصل آلاف.
//
// شغّله بـ: flutter test test/core/format_number_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';

void main() {
  test('الإشارة قبل الرقم من غير فاصل', () {
    expect(formatNumberAr(-100), '-١٠٠');
    expect(formatNumberAr(-62000), '-٦٢٬٠٠٠');
  });

  test('الموجب زي ما هو', () {
    expect(formatNumberAr(100), '١٠٠');
    expect(formatNumberAr(62000), '٦٢٬٠٠٠');
  });
}
