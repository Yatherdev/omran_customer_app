// صورة مرجعية لشاشة الإيصال (الاتجاه أ).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fonts.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/presentation/features/payment/receipt_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

const receipt = PaymentReceipt(
  receiptNo: 'RC-01028',
  issuedAt: '2026-12-20T10:00:00Z',
  paidAt: '2026-12-20T10:00:00Z',
  amountEgp: 40000,
  method: 'bank',
  kind: 'deposit',
  orderNumber: 'OM-001164',
  customerName: 'أحمد ياسر',
  customerPhone: '01507116315',
  orderTotalEgp: 100000,
  orderPaidEgp: 40000,
  orderRemainingEgp: 60000,
  companyName: 'عمران',
  companyAddress: 'القاهرة',
  companyPhone: '01507116315',
);

Widget _host({Size size = const Size(390, 844), double scale = 1}) =>
    ProviderScope(
      overrides: [
        receiptProvider('p1').overrideWith((ref) async => receipt),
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
            child: ReceiptScreen(paymentId: 'p1'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('الإيصال — الاتجاه أ', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    // الصور بتتحمّل async؛ بنسيب وقت حقيقي عشان اللوجو يظهر في اللقطة.
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../goldens/receipt_screen.png'));
  });

  for (final size in const [Size(360, 800), Size(320, 568)]) {
    testWidgets('الإيصال ${size.width.toInt()}', (tester) async {
      await loadAppFonts();
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_host(size: size, scale: 1.3));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('إيصال دفع'), findsWidgets);
    });
  }
}
