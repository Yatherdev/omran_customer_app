// صورة مرجعية لشاشة التحويل (الاتجاه أ: ورقة تعليمات رسمية).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/transfer_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _fonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
  ]) {
    final l = FontLoader(s[0]);
    l.addFont(Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)));
    await l.load();
  }
}

const pay = OrderPayment(
  id: 'p1',
  requestId: 'r1',
  kind: 'deposit',
  amountEgp: 18600,
  method: 'vodafone_cash',
  state: 'due',
);

Widget _host({Size size = const Size(390, 844), double scale = 1}) =>
    ProviderScope(
      overrides: [
        depositPaymentProvider('r1').overrideWith((ref) async => pay),
        publicConfigProvider.overrideWith((ref) async => <String, dynamic>{
              'vodafone_number': '01507116315',
            }),
        orderNumberProvider('r1').overrideWith((ref) async => 'OM-001033'),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(Sizes(
            width: size.width, height: size.height, scale: 1, textScale: scale)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: TransferInstructionsScreen(
                requestId: 'r1', method: 'vodafone_cash'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('شاشة التحويل — الاتجاه أ', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/transfer_screen.png'),
    );
  });

  // الشاشة على موبايل صغير وبخط مكبّر: مفيش overflow ولا زرار بيتقطع.
  for (final size in const [Size(360, 640), Size(320, 568)]) {
    testWidgets('شاشة التحويل ${size.width.toInt()}', (tester) async {
      await _fonts();
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_host(size: size, scale: 1.3));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('أكد التحويل'), findsOneWidget);
    });
  }
}
