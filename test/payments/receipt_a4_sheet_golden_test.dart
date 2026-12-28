// ورقة الإيصال A4 — رندر الصفحة كاملة.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fonts.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/presentation/features/payment/receipt_a4_sheet.dart';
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

void main() {
  testWidgets('ورقة الإيصال A4', (tester) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(kA4);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(Sizes(
            width: kA4.width, height: kA4.height, scale: 1, textScale: 1)),
        debugShowCheckedModeBanner: false,
        home: const MediaQuery(
          data: MediaQueryData(size: kA4),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: ReceiptA4Sheet(receipt: receipt),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // الصور بتتحمّل async؛ بنسيب وقت حقيقي عشان اللوجو يظهر في اللقطة.
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../goldens/receipt_a4.png'));
  });
}
