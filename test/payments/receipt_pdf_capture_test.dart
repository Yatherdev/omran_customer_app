// الـPDF اللي بيتعمل على تليفون حقيقي: الورقة لازم تتقاس A4 كاملة على
// أي كثافة شاشة وأي إعداد حجم خط، والتوقيعات تبان في آخر الصفحة.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/presentation/features/payment/receipt_a4_sheet.dart';
import 'package:omran/presentation/features/payment/receipt_screen.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

const _receipt = PaymentReceipt(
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

/// نفس بنية شاشة الإيصال: جسم الشاشة اللي فيه الورقة مرسومة بره.
Widget _screenBody(GlobalKey key, Size body, double dpr, double textScale) {
  return MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(
      Sizes(width: body.width, height: body.height, scale: 1, textScale: 1),
    ),
    debugShowCheckedModeBanner: false,
    home: MediaQuery(
      data: MediaQueryData(
        size: body,
        devicePixelRatio: dpr,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Stack(
            clipBehavior: Clip.none,
            children: [
              const SizedBox.expand(),
              ReceiptA4Capture(boundaryKey: key, receipt: _receipt),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  // كثافات شاشات حقيقية وإعدادات خط النظام.
  const cases = <(double, double)>[
    (2.625, 1.0),
    (3.0, 1.3),
    (3.5, 1.5),
    (3.0, 1.0),
    (2.625, 1.5),
  ];

  for (final c in cases) {
    final dpr = c.$1;
    final scale = c.$2;
    testWidgets('الورقة A4 كاملة على كثافة $dpr وخط $scale', (tester) async {
      await loadAppFonts();
      const body = Size(360, 800); // مقاس جسم الشاشة على تليفون ضيق
      tester.view.physicalSize = Size(body.width * dpr, body.height * dpr);
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);

      final key = GlobalKey();
      await tester.pumpWidget(_screenBody(key, body, dpr, scale));
      await tester.pumpAndSettle();
      // الصور بتتحمّل async — بنسيب وقت حقيقي عشان اللوجو يرسم.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      expect(boundary.size.width, closeTo(kA4.width, 0.5));
      expect(boundary.size.height, closeTo(kA4.height, 0.5));

      final pdf = await tester.runAsync(() => buildReceiptPdf(boundary));
      final file = File('/tmp/omran-receipt-$dpr-$scale.pdf');
      file.writeAsBytesSync(pdf!);
      expect(file.lengthSync(), greaterThan(10000));

      final png = await tester.runAsync(
        () => boundary.toImage(pixelRatio: 2),
      );
      expect(png!.width, 1190);
      expect(png.height, 1684);
      png.dispose();
    });
  }
}
