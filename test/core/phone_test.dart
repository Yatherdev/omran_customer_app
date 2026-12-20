// اختبار توحيد أرقام الموبايل: الكيبورد العربي بيكتب ٠١٢، والرقم لازم
// يتقبل ويتحفظ لاتيني؛ والرقم اللي مش مصري أو ناقص بيترفض.
//
// شغّله بـ: flutter test test/core/phone_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/phone.dart';

void main() {
  group('normalizePhoneDigits', () {
    test('الأرقام العربي-هندية بتتحول للاتينية', () {
      expect(normalizePhoneDigits('٠١٠٢٣٤٥٦٧٨٩٠'), '01023456789');
    });

    test('الأرقام الفارسية بتتحول للاتينية', () {
      expect(normalizePhoneDigits('۰۱۰۲۳۴۵۶۷۸۹۰'), '01023456789');
    });

    test('المسافات والشرطات والأقواس بتتشال', () {
      expect(normalizePhoneDigits('010 2345 6789'), '01023456789');
      expect(normalizePhoneDigits('010-2345-6789'), '01023456789');
      expect(normalizePhoneDigits('(٠١٠) ٢٣٤٥ ٦٧٨٩'), '01023456789');
    });

    test('اللاتيني بيفضل زي ما هو', () {
      expect(normalizePhoneDigits('01507116315'), '01507116315');
    });

    test('نص فاضي بيرجع فاضي', () {
      expect(normalizePhoneDigits(''), '');
      expect(normalizePhoneDigits('   '), '');
    });
  });

  group('isValidEgyptianMobile', () {
    test('البادئات الصح بتتقبل', () {
      expect(isValidEgyptianMobile('01023456789'), isTrue);
      expect(isValidEgyptianMobile('01123456789'), isTrue);
      expect(isValidEgyptianMobile('01223456789'), isTrue);
      expect(isValidEgyptianMobile('01507116315'), isTrue);
    });

    test('بادئة مش موجودة أو طول غلط بيترفض', () {
      expect(isValidEgyptianMobile('01323456789'), isFalse);
      expect(isValidEgyptianMobile('0102345678'), isFalse);
      expect(isValidEgyptianMobile('010234567890'), isFalse);
      expect(isValidEgyptianMobile(''), isFalse);
    });

    test('الرقم العربي بيتقبل بعد التطبيع', () {
      expect(isValidEgyptianMobile(normalizePhoneDigits('٠١٥٠٧١١٦٣١٥')), isTrue);
    });
  });
}
