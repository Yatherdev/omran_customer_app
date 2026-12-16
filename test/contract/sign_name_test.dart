// توقيع العقد: الشيت بيرجّع الاسم اللي العميل كتبه، والفاضي مش توقيع.
// قبل كده الشيت كان بيرجّع true بس، والتوقيع بيتبعت باسم العميل من البروفايل
// — ولو العقد مالوش اسم كان بيتسجل بفاضي.
//
// شغّله بـ: flutter test test/contract/sign_name_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/journey/order_contract_screen.dart';

void main() {
  group('validateSignatureName', () {
    test('الاسم المكتوب بيرجع زي ما هو من غير مسافات زيادة', () {
      expect(validateSignatureName('  أحمد ياسر  '), 'أحمد ياسر');
    });

    test('فاضي أو مسافات بس = مفيش توقيع', () {
      expect(validateSignatureName(''), isNull);
      expect(validateSignatureName('   '), isNull);
      expect(validateSignatureName(null), isNull);
    });

    test('الاسم اللي جاي من العقد بيتنضف زي المكتوب', () {
      // نفس الدالة بتتنضف على initialName وعلى المكتوب، فمفيش اختلاف
      // بين اللي بيتعرض واللي بيتسجل.
      expect(validateSignatureName(' محمد\n'), 'محمد');
    });
  });
}
