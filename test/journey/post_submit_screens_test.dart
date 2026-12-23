// الشاشات اللي العميل بيشوفها بعد ما يبعت الطلب: بتترسم بالداتا الصح.
//
// كل شاشة هنا بتتغذّى بداتا وهمية بنفس شكل اللي جاي من الداتا بيز، وبنشوف
// إنها بترسم من غير استثناء وإن اللي مفروض يظهر فعلًا ظاهر.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/data/ops_config.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/data/delivery_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/data/warranty_repository.dart';
import 'package:omran/presentation/features/account/warranties_screen.dart';
import 'package:omran/presentation/features/finance/finance_screen.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/proof_screens.dart';
import 'package:omran/presentation/features/delivery/delivery_screen.dart';
import 'package:omran/presentation/features/journey/order_contract_screen.dart';
import 'package:omran/presentation/features/journey/order_production_screen.dart';
import 'package:omran/presentation/features/quote/quote_confirm_sheet.dart';
import 'package:omran/presentation/features/quote/quote_document.dart';
import 'package:omran/presentation/features/quote/quote_view_data.dart';
import 'package:omran/presentation/features/quote/quote_view_screen.dart';
import 'package:omran/presentation/features/payment/receipt_screen.dart';
import 'package:omran/presentation/features/new_request/sent_screen.dart';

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

/// مستودع طلبات بيرجّع صف واحد جاهز، من غير شبكة.
/// عقد جاهز للتوقيع زي اللي بترجّعه get_order_contract.
const _contract = <String, dynamic>{
  'customer_name': 'أحمد ياسر',
  'customer_phone': '01000000000',
  'contract': <String, dynamic>{
    'number': 'CT-OM-001033',
    'issued_at': '2026-12-16T10:00:00Z',
    'lead_days': 30,
    'warranty_months': 12,
    'replacement_days': 14,
    'delivery_date': '2027-01-15',
    'product_line': 'أثاث كامل — صالة وسفرة',
    'total_egp': 62000,
    'signed_at': null,
    'terms': 'الدفع على ٣ دفعات. الاستبدال خلال ١٤ يوم.',
    'payments': <Map<String, dynamic>>[
      <String, dynamic>{
        'kind': 'deposit',
        'amount_egp': 18600,
        'state': 'paid',
        'due_now': false,
      },
      <String, dynamic>{
        'kind': 'making',
        'amount_egp': 24800,
        'state': 'due',
        'due_now': true,
      },
      <String, dynamic>{
        'kind': 'delivery',
        'amount_egp': 18600,
        'state': 'due',
        'due_now': false,
      },
    ],
  },
};

/// مراحل الإنتاج زي ما get_order_stages بترجّعها للعميل.
const _stages = <String, dynamic>{
  'order_number': 'OM-001033',
  'lead_days': 30,
  'elapsed_days': 12,
  'delivery_date': '2027-01-15',
  'records': <Map<String, dynamic>>[
    <String, dynamic>{
      'stage_key': 'manufacturing',
      'happened_on': '2026-12-18',
      'note': 'النجارة خلصت',
      'photos': <Map<String, dynamic>>[],
    },
    <String, dynamic>{
      'stage_key': 'finishing',
      'happened_on': '2026-12-22',
      'note': 'الدهان',
      'photos': <Map<String, dynamic>>[],
    },
  ],
};

/// تسليم متسجل بضمان.
const _delivery = Delivery(
  id: 'd1',
  deliveredAt: '2027-01-14T10:00:00Z',
  rating: null,
  review: null,
  warrantyMonths: 12,
  warrantyStart: '2027-01-14',
  warrantyEnd: '2028-01-14',
);

/// مستودع تسليم بيرجّع تسليم جاهز من غير شبكة.
class _FakeDelivery implements DeliveryRepository {
  @override
  Future<Delivery?> fetchDelivery(String requestId) async => _delivery;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// مستودع رحلة بيقرا من خريطة جاهزة، من غير شبكة.
class _FakeJourney implements JourneyRepository {
  @override
  Future<Map<String, dynamic>> contract(String requestId) async => _contract;

  @override
  Future<Map<String, dynamic>> stages(String requestId) async => _stages;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// مستودع دفعات مش بينده شبكة: الشيت بيتعرض بس، مش بيتأكد.
class _FakePayments implements PaymentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
  requests: <FinanceRequestRow>[
    FinanceRequestRow(
      requestId: 'r1',
      orderNumber: 'OM-001033',
      status: 'in_production',
      titleAr: 'أثاث كامل',
      roomsCount: 3,
      totalEgp: 12500000,
      paidEgp: 9250000,
      remainingEgp: 3250000,
      dueNowEgp: 980000,
      dueNowCount: 1,
      nextDueKind: 'making',
    ),
  ],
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

/// عرض سعر كامل زي اللي بيوصل للعميل بعد المراجعة.
QuoteViewData _quoteView() {
  const doc = QuoteDocumentData(
    offerNumber: 'OM-001033-Q1',
    roomName: 'الصالة',
    issuedAt: null,
    validUntil: '2026-12-29',
    expired: false,
    clientName: 'أحمد ياسر',
    clientPhone: '01000000000',
    clientAddress: 'القاهرة',
    executionPeriod: '٤ أسابيع',
    warranty: '١٢ شهر',
    payments: '',
    pricingConfidence: 'confirmed',
    items: <QuoteDocLine>[
      QuoteDocLine(
        title: 'كنبة ٣ مقاعد',
        basisLine: 'قماش + خشب زان',
        amount: 24000,
      ),
      QuoteDocLine(title: 'طاولة سفرة', basisLine: 'خشب زان', amount: 18000),
    ],
    materials: <QuoteDocMaterial>[
      QuoteDocMaterial(name: 'قماش كتان', code: 'AL-07', kind: 'أقمشة'),
    ],
    total: 62000,
    depositPercent: 30,
    depositEgp: 18600,
    balanceEgp: 43400,
    vatNote: 'الأسعار مش شاملة ضريبة القيمة المضافة.',
    terms: <String>['الدفع على ٣ دفعات', 'التنفيذ يبدأ بعد الاعتماد'],
    exclusions: 'النقل خارج القاهرة',
    history: <QuoteDocHistoryRow>[
      QuoteDocHistoryRow(
        offerNumber: 'OM-001033-Q1',
        status: 'sent',
        isCurrent: true,
      ),
    ],
    versionStatus: 'sent',
    companyName: 'عمران',
    companyAddress: 'القاهرة',
    companyPhone1: '01064319430',
    companyPhone2: '01065757773',
    issuerName: 'م. عمر',
    payFirstPercent: 30,
    payMakingPercent: 40,
    payDeliveryPercent: 30,
    payFirstEgp: 18600,
    payMakingEgp: 24800,
    payDeliveryEgp: 18600,
  );
  const snapshot = QuoteSnapshot(
    offerId: 'o1',
    requestId: 'r1',
    orderNumber: 'OM-001033',
    offerNumber: 'OM-001033-Q1',
    issuedAt: null,
    validUntil: '2026-12-29',
    expired: false,
    clientName: 'أحمد ياسر',
    clientPhone: '01000000000',
    category: 'أثاث كامل',
    subtotal: 62000,
    transport: 0,
    installation: 0,
    total: 62000,
    items: <QuoteDocItem>[
      QuoteDocItem(
        title: 'كنبة ٣ مقاعد',
        spec: 'قماش + خشب زان',
        quantity: 1,
        lineTotal: 24000,
      ),
    ],
    depositPercent: 30,
    depositEgp: 18600,
    balanceEgp: 43400,
    termsAr: 'الدفع على ٣ دفعات',
    status: 'sent',
    versionStatus: 'sent',
    payFirstPercent: 30,
    payMakingPercent: 40,
    payDeliveryPercent: 30,
    payFirstEgp: 18600,
    payMakingEgp: 24800,
    payDeliveryEgp: 18600,
  );
  return const QuoteViewData(doc: doc, snapshot: snapshot, index: 1, count: 1);
}

List<Override> _overrides({
  PaymentReceipt receipt = _receipt,
  OpsConfig ops = OpsConfig.empty,
}) => <Override>[
  quoteViewProvider('v1').overrideWith((ref) async => _quoteView()),
  journeyRepositoryProvider.overrideWith((ref) => _FakeJourney()),
  deliveryRepositoryProvider.overrideWith((ref) => _FakeDelivery()),
  // من غير عميل realtime: مفيش قناة بتتفتح في التست.
  realtimeClientProvider.overrideWithValue(null),
  orderPaymentProvider('p1').overrideWith((ref) async => _bigPayment),
  orderNumberProvider('r1').overrideWith((ref) async => 'OM-001033'),
  financeProvider.overrideWith((ref) async => _finance),
  requestRepositoryProvider.overrideWith((ref) => _FakeRequests(_sentRow)),
  opsConfigProvider.overrideWith((ref) async => ops),
  myWarrantiesProvider.overrideWith((ref) async => _warranties),
  receiptProvider('p1').overrideWith((ref) async => receipt),
];

Widget _host(
  Widget screen,
  Size size,
  double scale, {
  PaymentReceipt receipt = _receipt,
  OpsConfig ops = OpsConfig.empty,
}) => ProviderScope(
  overrides: _overrides(receipt: receipt, ops: ops),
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
  // الشاشات اللي بتكتب تاريخ عربي محتاجة بيانات اللغة.
  setUpAll(() async {
    await initializeDateFormatting('ar', null);
  });

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(390, 844),
    double scale = 1,
    PaymentReceipt receipt = _receipt,
    OpsConfig ops = OpsConfig.empty,
  }) async {
    await _loadFonts();
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_host(screen, size, scale, receipt: receipt, ops: ops));
    await tester.pumpAndSettle();
  }

  testWidgets('استلمنا طلبك: رقم الطلب والقسم ظاهرين', (tester) async {
    await pump(tester, const SentScreen(requestId: 'r1'));
    expect(tester.takeException(), isNull);
    expect(find.text('استلمنا طلبك'), findsOneWidget);
    expect(find.textContaining('OM-001033'), findsWidgets);
    expect(find.text('أثاث كامل'), findsWidgets);
  });

  testWidgets('استلمنا طلبك: مفيش وعد بمدة صلاحية ثابتة', (tester) async {
    // الإعداد متظبط على ١٥ يوم — الشاشة لازم تفضل تقول إن التاريخ في العرض،
    // مش توعد برقم، لأن الموظف ممكن يختار مدة تانية وقت الإرسال.
    await pump(
      tester,
      const SentScreen(requestId: 'r1'),
      ops: const OpsConfig(quoteValidDays: 15),
    );
    expect(tester.takeException(), isNull);
    expect(
      find.text('بعد المراجعة، ومكتوب فيه تاريخ انتهاء صلاحيته'),
      findsOneWidget,
    );
    expect(find.textContaining('ساري'), findsNothing);
    expect(find.textContaining('١٥ يوم'), findsNothing);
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
    testWidgets('استلمنا طلبك من غير overflow ${size.width.toInt()}', (
      tester,
    ) async {
      await pump(
        tester,
        const SentScreen(requestId: 'r1'),
        size: size,
        scale: 1.3,
        ops: const OpsConfig(quoteValidDays: 15),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('استلمنا طلبك'), findsOneWidget);
    });
  }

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

  for (final size in const [Size(390, 844), Size(360, 640), Size(320, 568)]) {
    testWidgets('عرض السعر ${size.width.toInt()}', (tester) async {
      await pump(
        tester,
        const QuoteViewScreen(versionId: 'v1'),
        size: size,
        scale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('عرض السعر'), findsWidgets);
      expect(find.textContaining('كنبة ٣ مقاعد'), findsWidgets);
    });
  }

  // الشيت زي ما بيتفتح فعلاً: modal bottom sheet على الشاشة.
  for (final size in const [Size(390, 844), Size(360, 640), Size(320, 568)]) {
    testWidgets('شيت الاعتماد ${size.width.toInt()}', (tester) async {
      await pump(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => QuoteConfirmSheet(
                  snapshot: _quoteView().snapshot,
                  repository: _FakePayments(),
                ),
              ),
              child: const Text('افتح'),
            ),
          ),
        ),
        size: size,
        scale: 1.3,
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('فودافون كاش'), findsWidgets);
    });
  }

  for (final size in const [Size(390, 844), Size(360, 640), Size(320, 568)]) {
    testWidgets('العقد ${size.width.toInt()}', (tester) async {
      await pump(
        tester,
        const OrderContractScreen(requestId: 'r1'),
        size: size,
        scale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('CT-OM-001033'), findsWidgets);
    });
  }

  for (final size in const [Size(390, 844), Size(360, 640), Size(320, 568)]) {
    testWidgets('الإنتاج ${size.width.toInt()}', (tester) async {
      await pump(
        tester,
        const OrderProductionScreen(requestId: 'r1'),
        size: size,
        scale: 1.3,
      );
      expect(tester.takeException(), isNull);
      // عدّاد الأيام أول حاجة، وقايمة المراحل تحته — بننزل لها.
      expect(find.byKey(const ValueKey('duration_bar')), findsOneWidget);
      await tester.scrollUntilVisible(find.text('التصنيع'), 200);
      expect(find.text('التصنيع'), findsWidgets);
    });

    testWidgets('التسليم ${size.width.toInt()}', (tester) async {
      await pump(
        tester,
        const DeliveryScreen(requestId: 'r1'),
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

  // الموافقة على الشروط: الزرار مقفول لحد ما المربع يتعلّم، واللينك يفتح النص.
  testWidgets('الموافقة على الشروط: الزرار مقفول واللينك بيفتح الشروط', (
    tester,
  ) async {
    await pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => QuoteConfirmSheet(
                snapshot: _quoteView().snapshot,
                repository: _FakePayments(),
              ),
            ),
            child: const Text('افتح'),
          ),
        ),
      ),
      size: const Size(390, 844),
      scale: 1.0,
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ادفع الدفعة الأولى وابدأ التنفيذ'));
    await tester.pumpAndSettle();
    expect(find.text('لازم توافق على الشروط الأول.'), findsNothing);

    expect(find.text('الشروط والأحكام'), findsOneWidget);
    await tester.tap(find.text('الشروط والأحكام'));
    await tester.pumpAndSettle();
    expect(find.text('الدفع على ٣ دفعات'), findsWidgets);
    await tester.tap(find.text('تمام'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('أوافق على شروط التنفيذ والاستبدال'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ادفع الدفعة الأولى وابدأ التنفيذ'));
    await tester.pumpAndSettle();
    expect(find.text('لازم توافق على الشروط الأول.'), findsNothing);
  });
}
