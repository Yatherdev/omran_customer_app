// اختبار تجميع الأرقام: الإشارة السالبة مش رقم، فمابتاخدش فاصل آلاف.
//
// شغّله بـ: flutter test test/core/format_number_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';

void main() {
  // الرقم بيرجع معزول LTR (U+2066 … U+2069) عشان الفواصل ما تتقلبش في نص
  // عربي — العزل جزء من التنسيق.
  test('الإشارة قبل الرقم من غير فاصل', () {
    expect(formatNumberAr(-100), '\u2066-١٠٠\u2069');
    expect(formatNumberAr(-62000), '\u2066-٦٢,٠٠٠\u2069');
  });

  test('الموجب زي ما هو', () {
    expect(formatNumberAr(100), '\u2066١٠٠\u2069');
    expect(formatNumberAr(62000), '\u2066٦٢,٠٠٠\u2069');
  });
}
