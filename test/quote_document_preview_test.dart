import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/quote/quote_document.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  final specs = <List<String>>[
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
    // المستند بيستخدم خط الثيم (Noto Sans Arabic) بعد توحيد الخطوط.
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
  ];
  for (final s in specs) {
    final loader = FontLoader(s[0]);
    final bytes = File(s[1]).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

QuoteDocumentData _sample({String confidence = 'estimate', String status = 'sent'}) {
  return QuoteDocumentData(
    offerNumber: '26/001',
    roomName: 'المطبخ',
    issuedAt: DateTime(2026, 12, 16),
    validUntil: '2026-12-23',
    expired: false,
    clientName: 'عميل تجريبي',
    clientPhone: '01000000000',
    clientAddress: 'القاهرة — عنوان تجريبي',
    executionPeriod: '٣٠ يوم عمل',
    warranty: '٥ سنوات هيكل',
    payments: '٪٣٠ / ٪٤٠ / ٪٣٠',
    pricingConfidence: confidence,
    items: const [
      QuoteDocLine(title: 'وحدات المطبخ', basisLine: '٤٢ متر طولي × ١٬٢٠٠ ج.م للمتر الطولي', amount: 42000),
      QuoteDocLine(title: 'رخام السطح', basisLine: '١٣٫٢ متر مربع × ٣٠٠ ج.م للمتر المربع', amount: 9600),
      QuoteDocLine(title: 'أدراج إضافية', basisLine: '٤ وحدات × ٢٬٠٠٠ ج.م للوحدة', amount: 8000),
      QuoteDocLine(title: 'تركيب وإكسسوار', basisLine: 'سعر مباشر', amount: 2400),
    ],
    materials: const [
      QuoteDocMaterial(name: 'وش ألمنيوم', code: 'AL-07', kind: 'معدن'),
      QuoteDocMaterial(name: 'رخام جرانيت', code: 'GR-04', kind: 'حجر'),
      QuoteDocMaterial(name: 'أدراج عادية', code: 'DR-01', kind: 'خشب'),
    ],
    total: 62000,
    depositPercent: 30,
    depositEgp: 18600,
    balanceEgp: 43400,
    vatNote: 'الأسعار غير شاملة ضريبة القيمة المضافة (١٤٪) — تُضاف على الفاتورة عند الاعتماد.',
    terms: const [
      'العرض ساري ٧ أيام من تاريخ الإصدار، ولا يُعتمد بعد انتهاء الصلاحية.',
      'التسعير التقديري يصبح نهائيًا بعد تأكيد المقاسات أو المعاينة النهائية.',
      'الموافقة على عرض واحد تُلغي باقي عروض الطلب فورًا.',
      'العرض لا يُعدَّل بعد الإرسال؛ أي تعديل يُصدر عرضًا جديدًا برقم جديد، ويبقى القديم محفوظًا في سجل الطلب.',
      'الاعتماد يُسجَّل بختم وتاريخ واسم من وافق.',
      'مدة التنفيذ من تاريخ الاعتماد، والمقدم عند التعاقد والباقي على دفعتين.',
    ],
    exclusions: 'أعمال الكهرباء والسباكة والتشطيبات المدنية، وأي بند غير مذكور أعلاه — يُقدَّم له عرض منفصل.',
    history: const [
      QuoteDocHistoryRow(offerNumber: '26/001', status: 'sent', isCurrent: true),
    ],
    versionStatus: status,
    companyName: 'عمران للأثاث والتصنيع',
    companyAddress: 'طريق جمصة الساحلي — الروضة / طلخا / دقهلية',
    companyPhone1: '01507116315',
    companyPhone2: '01065757773',
    issuerName: 'موظف',
  );
}

Widget _harness(QuoteDocumentData data) {
  return MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    debugShowCheckedModeBanner: false,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(358, 1400), textScaler: TextScaler.noScaling),
        child: Material(
          color: const Color(0xFFF0EDE9),
          child: SingleChildScrollView(
            child: RepaintBoundary(
              child: SizedBox(width: 358, child: QuoteDocument(data: data)),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  // Decode the brand assets before the golden is taken.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pending quote sheet renders', (tester) async {
    await _loadFonts();
    await tester.binding.setSurfaceSize(const Size(358, 1400));
    await tester.pumpWidget(_harness(_sample()));
    await _settle(tester);
    await expectLater(find.byType(QuoteDocument), matchesGoldenFile('quote_sheet.png'));
  });

  testWidgets('approved quote sheet renders', (tester) async {
    await _loadFonts();
    await tester.binding.setSurfaceSize(const Size(358, 1400));
    await tester.pumpWidget(
      _harness(_sample(confidence: 'confirmed', status: 'accepted')),
    );
    await _settle(tester);
    await expectLater(find.byType(QuoteDocument), matchesGoldenFile('quote_sheet_approved.png'));
  });

  test('خلية الدفعات: النسب بس، مش نص الشروط', () {
    expect(quotePaymentSplitAr(first: 40, making: 30, delivery: 30),
        ltrIsolate('٪٤٠/٪٣٠/٪٣٠'));
    // مفيش تقسيم تلاتي: نسبة المقدم لوحدها.
    expect(quotePaymentSplitAr(deposit: 25), ltrIsolate('٪٢٥'));
    // ولا حاجة معروفة: سطر فاضي، والشاشة بتحط «—».
    expect(quotePaymentSplitAr(), '');
  });

  testWidgets('المستند مابيحطش نص الشروط في خلية الدفعات', (tester) async {
    await _loadFonts();
    final data = QuoteDocumentData.fromApi(
      <String, dynamic>{
        'offer_number': '26/009',
        'room_name': 'سفرة',
        'client_name': 'عميل',
        'client_phone': '01000000000',
        'total': 50000,
        'deposit_percent': 40,
        'deposit_egp': 20000,
        'balance_egp': 30000,
        'pay_first_percent': 40,
        'pay_making_percent': 30,
        'pay_delivery_percent': 30,
        'pay_first_egp': 20000,
        'pay_making_egp': 15000,
        'pay_delivery_egp': 15000,
        // النص الكامل — مكانه شيت الاعتماد، وممنوع يدخل خلية.
        'terms_ar': '١. نطاق العرض: يشمل البنود والكميات والمقاسات والخامات.',
        'terms': <String>['العرض ساري للمدة المكتوبة في رأس العرض.'],
        'items': <dynamic>[],
        'materials': <dynamic>[],
        'company': <String, dynamic>{'name': 'عمران', 'phone1': '01000000000'},
        'version_status': 'sent',
      },
      const <dynamic>[],
    );
    expect(data.payments, ltrIsolate('٪٤٠/٪٣٠/٪٣٠'));

    for (final width in <double>[390, 360, 320]) {
      await tester.binding.setSurfaceSize(Size(width, 1600));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(size: Size(width, 1600)),
            child: SingleChildScrollView(
              child: SizedBox(width: width, child: QuoteDocument(data: data)),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'عرض $width');
      expect(find.textContaining('نطاق العرض'), findsNothing);
      expect(find.text(ltrIsolate('٪٤٠/٪٣٠/٪٣٠')), findsOneWidget);
    }
  });
}
