// تعليمات الدفع من app_config: بتظهر فوق طرق الدفع، والفاضي مش بيعرض أي حاجة.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/transfer_screen.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

const _text = 'حوّل المبلغ على المحفظة، واكتب رقم الطلب في خانة الملاحظات.';

const pay = OrderPayment(
  id: 'p1',
  requestId: 'r1',
  kind: 'deposit',
  amountEgp: 18600,
  method: 'vodafone_cash',
  state: 'due',
);

Widget _host(Map<String, dynamic> config,
        {Size size = const Size(390, 844)}) =>
    ProviderScope(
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
            Sizes(width: size.width, height: size.height, scale: 1, textScale: 1)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: TransferInstructionsScreen(
                requestId: 'r1', method: 'vodafone_cash'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('المفتاح فاضي: مفيش بلوك تعليمات', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String, dynamic>{
      'vodafone_number': '01507116315',
      'instructions': '',
    }));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(_text), findsNothing);
    // الحالة الفاضية = الشكل القديم بالحرف.
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../goldens/transfer_screen_empty.png'));
  });

  testWidgets('المفتاح مش موجود خالص: مفيش بلوك', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String, dynamic>{
      'vodafone_number': '01507116315',
    }));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(_text), findsNothing);
  });

  testWidgets('المفتاح فيه نص: البلوك بيظهر فوق طرق الدفع', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String, dynamic>{
      'vodafone_number': '01507116315',
      'instructions': _text,
    }));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(_text), findsOneWidget);
    // البلوك فوق عنوان «طريقة الدفع».
    final block = tester.getTopLeft(find.text(_text)).dy;
    final methods = tester.getTopLeft(find.text('طريقة الدفع')).dy;
    expect(block, lessThan(methods));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../goldens/transfer_screen_instructions.png'));
  });
}
