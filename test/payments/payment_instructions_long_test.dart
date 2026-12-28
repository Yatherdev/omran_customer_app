// تعليمات الدفع: نص طويل متعدد الأسطر وفيه لينك — من غير قصّ ولا بلوك فاضي.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/transfer_screen.dart';
import 'package:omran/presentation/features/payment/transfer_proof_view.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

const _longText = '''
تعليمات الدفع:
حوّل على رقم المحفظة 01507116315، وبعدها اكتب رقم الطلب في خانة الملاحظات.
لو المبلغ أكبر من الحد اليومي، حوّل على مرتين وارفع صورتين.
الشروط كاملة على omran.example.com/pay
وفي حالة أي مشكلة كلّمنا على 01065757773.
التحويل بيظهر عندنا خلال ساعة، والتأكيد بيتم في نفس اليوم.
من فضلك اكتب اسمك في خانة البيان عشان نلاقي التحويل بسرعة.
شكرًا لتعاملك مع عمران.''';

const pay = OrderPayment(
  id: 'p1',
  requestId: 'r1',
  kind: 'deposit',
  amountEgp: 18600,
  method: 'vodafone_cash',
  state: 'due',
);

Widget _host(Map<String, dynamic> config) => ProviderScope(
      overrides: [
        depositPaymentProvider('r1').overrideWith((ref) async => pay),
        publicConfigProvider.overrideWith((ref) async => config),
        orderNumberProvider('r1').overrideWith((ref) async => 'OM-001033'),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1)),
        debugShowCheckedModeBanner: false,
        home: const MediaQuery(
          data: MediaQueryData(size: Size(390, 844)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: TransferInstructionsScreen(
                requestId: 'r1', method: 'vodafone_cash'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('نص طويل متعدد الأسطر وفيه لينك: بيتعرض كامل', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String, dynamic>{
      'vodafone_number': '01507116315',
      'instructions': _longText,
    }));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('حوّل على رقم المحفظة'), findsOneWidget);
    expect(find.textContaining('omran.example.com/pay'), findsOneWidget);
    expect(find.textContaining('شكرًا لتعاملك مع عمران'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../goldens/transfer_screen_instructions_long.png'));
  });

  testWidgets('نص مسافات وسطور بس: مفيش بلوك', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String, dynamic>{
      'vodafone_number': '01507116315',
      'instructions': '   \n\n   ',
    }));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('حوّل على رقم المحفظة'), findsNothing);
  });

  test('تقسيم النص: اللينكات بتتقسم لوحدها', () {
    final parts = splitInstructionLinks('شوف omran.example.com/pay بعدين ادفع');
    expect(parts.length, 3);
    expect(parts[0].text, 'شوف ');
    expect(parts[1].isLink, isTrue);
    expect(parts[1].text, 'omran.example.com/pay');
    expect(parts[2].text, ' بعدين ادفع');

    final none = splitInstructionLinks('مفيش لينك هنا');
    expect(none.length, 1);
    expect(none.single.isLink, isFalse);

    final http = splitInstructionLinks('https://omran.example.com/a?b=1 ثم تاني');
    expect(http.first.isLink, isTrue);
    expect(http.first.text, 'https://omran.example.com/a?b=1');
  });
}
