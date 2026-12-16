// اختبار أرقام app_config: القيمة الفاضية أو الـplaceholder لازم ترجع null
// (الشاشة بتخفي السطر)، والرقم الصح بيظهر بالعربي.
//
// شغّله بـ: flutter test test/core/config_numbers_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/config_numbers.dart';

void main() {
  group('parseConfigCount', () {
    test('القيمة الفاضية مش رقم', () {
      expect(parseConfigCount(null), isNull);
      expect(parseConfigCount(''), isNull);
      expect(parseConfigCount('   '), isNull);
    });

    test('placeholder المالك مش رقم', () {
      expect(parseConfigCount('TODO-OWNER 24'), isNull);
    });

    test('النص الرقمي والرقم الحقيقي بيتقروا', () {
      expect(parseConfigCount('24'), 24);
      expect(parseConfigCount(48), 48);
      expect(parseConfigCount(' 7 '), 7);
      expect(parseConfigCount(24.0), 24);
      expect(parseConfigCount('24.0'), 24);
    });

    test('الصفر والسالب والنص اللي مش رقم مش مدد', () {
      expect(parseConfigCount('0'), isNull);
      expect(parseConfigCount(-3), isNull);
      expect(parseConfigCount('كذا ساعة'), isNull);
    });
  });

  group('صياغة المدد', () {
    test('الساعات', () {
      expect(hoursPhrase(24), '٢٤ ساعة');
      expect(hoursPhrase(1), 'ساعة واحدة');
      expect(hoursPhrase(2), 'ساعتين');
      expect(workHoursPhrase(24), '٢٤ ساعة عمل');
      expect(workHoursPhrase(1), 'ساعة عمل واحدة');
    });

    test('الأيام', () {
      expect(daysPhrase(7), '٧ أيام');
      expect(daysPhrase(1), 'يوم واحد');
      expect(daysPhrase(2), 'يومين');
    });
  });
}
