// الشاشات اللي العميل بيشوفها بعد ما يبعت الطلب: بتترسم بالداتا الصح.
//
// كل شاشة هنا بتتغذّى بداتا وهمية بنفس شكل اللي جاي من الداتا بيز، وبنشوف
// إنها بترسم من غير استثناء وإن اللي مفروض يظهر فعلًا ظاهر.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/data/ops_config.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/data/warranty_repository.dart';
import 'package:omran/presentation/features/account/warranties_screen.dart';
import 'package:omran/presentation/features/finance/finance_screen.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/proof_screens.dart';
import 'package:omran/presentation/features/payment/receipt_screen.dart';
import 'package:omran/presentation/features/request/sent_screen.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
    ['IBMPlexSansArabic', 'assets/fonts/IBMPlexSansArabic-Regular.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-ExtraBold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Black.ttf'],
  ]) {
    final loader = FontLoader(s[0]);
    final bytes = File(s[1]).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// مستودع طلبات بيرجّع صف واحد جاهز، من غير شبكة.
class _FakeRequests implements RequestRepository {
  _FakeRequests(this.row);

  final Map<String, dynamic>? row;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async => row;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _sentRow = <String, dynamic>{
  'id': 'r1',
  'order_number': 'OM-001033',
  'status': 'submitted',
  'work_type': 'full_furnishing',
  'draft': false,
  'categories': <String, dynamic>{'name_ar': 'أثاث كامل'},
};

const _warranties = <SectionWarranty>[
  SectionWarranty(
    id: 'w1',
    requestId: 'r1',
    orderNumber: 'OM-001033',
    titleAr: 'مطبخ',
    months: 12,
    startsOn: '2026-12-01',
    endsOn: '2027-12-01',
    daysLeft: 347,
    state: WarrantyState.active,
  ),
];

const _receipt = PaymentReceipt(
  receiptNo: 'RC-000118',
  issuedAt: '2026-12-16T10:00:00Z',
  paidAt: '2026-12-16T10:00:00Z',
  amountEgp: 18600,
  method: 'vodafone_cash',
  kind: 'deposit',
  orderNumber: 'OM-001033',
  customerName: 'أحمد ياسر',
  customerPhone: '01000000000',
  orderTotalEgp: 62000,
  orderPaidEgp: 18600,
  orderRemainingEgp: 43400,
  companyName: 'عمران',
  companyAddress: 'القاهرة',
  companyPhone: '01064319430',
);

const _bigReceipt = PaymentReceipt(
  receiptNo: 'RC-000119',
  issuedAt: '2026-12-16T10:00:00Z',
  paidAt: '2026-12-16T10:00:00Z',
  amountEgp: 1250000,
  method: 'instapay',
  kind: 'balance',
  orderNumber: 'OM-001033',
  customerName: 'أحمد ياسر',
  customerPhone: '01000000000',
  orderTotalEgp: 2450000,
  orderPaidEgp: 1250000,
  orderRemainingEgp: 1200000,
  companyName: 'عمران',
  companyAddress: 'القاهرة',
  companyPhone: '01064319430',
);

/// حساب مالي بإجمالي كبير: بيتغطى بالكامل من غير overflow.
const _finance = FinanceSnapshot(
  contractedEgp: 12500000,
  paidEgp: 9250000,
  remainingEgp: 3250000,
  dueNowEgp: 980000,
  dueNowCount: 1,
  requests: <FinanceRequestRow>[],
  recentPayments: <FinancePaymentRow>[],
  paymentsCount: 3,
  receiptsCount: 2,
);

/// دفعة كبيرة: صفوف الملخص لازم تستحملها على تليفون صغير.
const _bigPayment = OrderPayment(
  id: 'p1',
  requestId: 'r1',
  kind: 'balance',
  amountEgp: 1250000,
  method: 'instapay',
  state: 'due',
);

List<Override> _overrides({PaymentReceipt receipt = _receipt}) => <Override>[
  orderPaymentProvider('p1').overrideWith((ref) async => _bigPayment),
  orderNumberProvider('r1').overrideWith((ref) async => 'OM-001033'),
  financeProvider.overrideWith((ref) async => _finance),
  requestRepositoryProvider.overrideWith((ref) => _FakeRequests(_sentRow)),
  opsConfigProvider.overrideWith((ref) async => OpsConfig.empty),
  myWarrantiesProvider.overrideWith((ref) async => _warranties),
  receiptProvider('p1').overrideWith((ref) async => receipt),
];

Widget _host(
  Widget screen,
  Size size,
  double scale, {
  PaymentReceipt receipt = _receipt,
}) => ProviderScope(
  overrides: _overrides(receipt: receipt),
  child: MaterialApp(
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
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(390, 844),
    double scale = 1,
    PaymentReceipt receipt = _receipt,
  }) async {
    await _loadFonts();
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_host(screen, size, scale, receipt: receipt));
    await tester.pumpAndSettle();
  }

  testWidgets('استلمنا طلبك: رقم الطلب والقسم ظاهرين', (tester) async {
    await pump(tester, const SentScreen(requestId: 'r1'));
    expect(tester.takeException(), isNull);
    expect(find.text('استلمنا طلبك'), findsOneWidget);
    expect(find.text('OM-001033'), findsWidgets);
    expect(find.text('أثاث كامل'), findsWidgets);
  });

  testWidgets('ضماناتي: الضمان النشط ظاهر', (tester) async {
    await pump(tester, const WarrantiesScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('ضماناتي'), findsWidgets);
    expect(find.text('مطبخ'), findsWidgets);
  });

  testWidgets('الإيصال: رقم الإيصال ورقم الطلب ظاهرين', (tester) async {
    await pump(tester, const ReceiptScreen(paymentId: 'p1'));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('RC-000118'), findsWidgets);
    expect(find.textContaining('OM-001033'), findsWidgets);
  });

  for (final size in const [Size(390, 844), Size(360, 640), Size(320, 568)]) {
    testWidgets('حسابي المالي بإجمالي كبير ${size.width.toInt()}', (
      tester,
    ) async {
      await pump(tester, const FinanceScreen(), size: size, scale: 1.3);
      expect(tester.takeException(), isNull);
      expect(find.text('حسابي المالي'), findsWidgets);
    });
  }

  for (final size in const [Size(360, 640), Size(320, 568)]) {
    testWidgets('إثبات التحويل بمبلغ كبير ${size.width.toInt()}', (
      tester,
    ) async {
      await pump(
        tester,
        const PaymentProofScreen(requestId: 'r1', paymentId: 'p1'),
        size: size,
        scale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  }

  // مبلغ كبير على تليفون صغير وبخط مكبّر: المبلغ بيصغّر جوه الكارت.
  for (final size in const [Size(360, 640), Size(320, 568)]) {
    testWidgets('الإيصال بمبلغ كبير ${size.width.toInt()}', (tester) async {
      await pump(
        tester,
        const ReceiptScreen(paymentId: 'p1'),
        size: size,
        scale: 1.3,
        receipt: _bigReceipt,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
