// الشاشات على موبايل صغير وبخط مكبّر: مفيش overflow.
//
// بيشغّل الشاشة على ٣٦٠×٦٤٠ و٣٢٠×٥٦٨، وبـtextScale ١٫٠ و١٫٣، وبيتأكد إن
// مفيش استثناء رسم. الشاشات اللي محتاجة داتا بتتغطى بمزوّدين وهميين.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';
import 'package:omran/presentation/features/payment/receipt_screen.dart';
import 'package:omran/presentation/features/payment/proof_screens.dart';
import 'package:omran/presentation/features/payment/transfer_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-ExtraBold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Black.ttf'],
  ]) {
    final loader = FontLoader(s[0]);
    final bytes = File(s[1]).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
  // أيقونات Material في اللقطات: من غيرها بتطلع مربعات فاضية.
  final iconFont = File(
    '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.view(iconFont.readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

const _payment = OrderPayment(
  id: 'p1',
  requestId: 'r1',
  kind: 'deposit',
  amountEgp: 18600,
  method: 'vodafone_cash',
  state: 'due',
);

const _rows = <OrderPaymentRow>[
  OrderPaymentRow(
    id: 'p1',
    kind: 'deposit',
    amountEgp: 18600,
    percent: 30,
    state: 'paid',
    rejectReason: null,
    dueNow: false,
    dueAt: null,
    paidAt: '2026-12-16T10:00:00Z',
  ),
  OrderPaymentRow(
    id: 'p2',
    kind: 'making',
    amountEgp: 24800,
    percent: 40,
    state: 'due',
    rejectReason: null,
    dueNow: true,
    dueAt: '2026-12-19T10:00:00Z',
    paidAt: null,
  ),
];

/// إيصال بمبلغ معيّن: الورقة كلها لازم تستحمل أرقام من ٦ و٧ خانات.
PaymentReceipt _receipt(double amount) => PaymentReceipt(
  receiptNo: 'RC-000118',
  issuedAt: '2026-12-16T10:00:00Z',
  paidAt: '2026-12-16T10:00:00Z',
  amountEgp: amount,
  method: 'vodafone_cash',
  kind: 'deposit',
  orderNumber: 'OM-001020',
  customerName: 'أحمد ياسر',
  customerPhone: '01000000000',
  orderTotalEgp: amount * 3,
  orderPaidEgp: amount,
  orderRemainingEgp: amount * 2,
  companyName: 'عمران',
  companyAddress: 'القاهرة',
  companyPhone: '01064319430',
);

List<Override> _overrides({PaymentReceipt? receipt}) => <Override>[
  if (receipt != null)
    receiptProvider('p1').overrideWith((ref) async => receipt),
  depositPaymentProvider('r1').overrideWith((ref) async => _payment),
  orderPaymentProvider('p1').overrideWith((ref) async => _payment),
  orderNumberProvider('r1').overrideWith((ref) async => 'OM-001020'),
  orderPaymentsProvider('r1').overrideWith((ref) async => _rows),
  requestRefundsProvider(
    'r1',
  ).overrideWith((ref) async => const <OrderRefundRow>[]),
  orderJourneyProvider('r1').overrideWith(
    (ref) async => <String, dynamic>{
      'cost': {'total': 62000, 'deposit': 18600},
    },
  ),
  publicConfigProvider.overrideWith(
    (ref) async => <String, dynamic>{
      'vodafone_number': '01507116315',
      'instapay_address': '01507116315',
    },
  ),
];

Widget _host(
  Widget screen,
  Size size,
  double scale, {
  PaymentReceipt? receipt,
}) => ProviderScope(
  overrides: _overrides(receipt: receipt),
  child: MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(
      Sizes(width: size.width, height: size.height, scale: 1, textScale: scale),
    ),
    debugShowCheckedModeBanner: false,
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: Directionality(textDirection: TextDirection.rtl, child: screen),
    ),
  ),
);

void main() {
  final screens = <String, Widget>{
    'تحويل الدفعة': const TransferInstructionsScreen(
      requestId: 'r1',
      method: 'vodafone_cash',
    ),
    'الدفعات': const PaymentDueScreen(requestId: 'r1'),
    'إثبات التحويل': const PaymentProofScreen(requestId: 'r1', paymentId: 'p1'),
  };

  // الإيصال بأرقام من ٦ و٧ خانات: المبلغ الكبير هو اللي بيكسر الورقة.
  for (final amount in const [123456.0, 1250000.0]) {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'الإيصال ${amount.toInt()} ${size.width.toInt()}x${size.height.toInt()} @$scale',
          (tester) async {
            await _loadFonts();
            await tester.binding.setSurfaceSize(size);
            await tester.pumpWidget(
              _host(
                const ReceiptScreen(paymentId: 'p1'),
                size,
                scale,
                receipt: _receipt(amount),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  for (final entry in screens.entries) {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          '${entry.key} ${size.width.toInt()}x${size.height.toInt()} @$scale',
          (tester) async {
            await _loadFonts();
            await tester.binding.setSurfaceSize(size);
            await tester.pumpWidget(_host(entry.value, size, scale));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
