// بيطلّع ملف الـPDF الحقيقي لعرض سعر بعدد بنود معيّن، عشان الصفحات تتفحص
// بعينها (صفحة صفحة) قبل أي رفع:
//
//   flutter test test/harness/renders/quote_pdf_render_test.dart \
//     --dart-define=QUOTE_ITEMS=20
//
// في التشغيل العادي للهارنس الاختبار ده بيتخطى (QUOTE_ITEMS فاضي)، زي
// هارنس صور «الجديد في النسخة».
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/quote/quote_document.dart';
import 'package:omran/presentation/features/quote/quote_pdf_export.dart';

import '../../support/fonts.dart';

QuoteDocumentData _doc(int n, {required double bigAmount}) {
  final items = <QuoteDocLine>[
    for (var i = 0; i < n; i++)
      QuoteDocLine(
        title: 'مطبخ ألمنيوم — وحدة ${i + 1}',
        basisLine: '300×260×60 سم',
        amount: i == 0 ? bigAmount : 746250,
      ),
  ];
  final total = items.fold<double>(0, (a, b) => a + b.amount);
  return QuoteDocumentData(
    offerNumber: 'OM-001033-Q1',
    roomName: 'مطبخ',
    issuedAt: DateTime(2026, 12, 30),
    validUntil: '2027-01-14',
    expired: false,
    clientName: 'أحمد محمد',
    clientPhone: '010 2345 6789',
    clientAddress: 'السنبلاوين، الدقهلية',
    executionPeriod: '٤٥ يوم',
    warranty: 'سنة',
    payments: '٪٤٠/٪٣٠/٪٣٠',
    pricingConfidence: 'confirmed',
    items: items,
    materials: const <QuoteDocMaterial>[],
    total: total,
    depositPercent: 40,
    depositEgp: total * 0.4,
    balanceEgp: total * 0.6,
    vatNote: '',
    terms: const <String>[
      'الأسعار سارية لغاية تاريخ الصلاحية المكتوب فوق.',
      'التنفيذ بيبدأ بعد اعتماد العرض ودفع المقدم.',
      'أي تعديل في المقاسات أو الخامات بيعمل عرض جديد.',
      'الضمان سنة على التصنيع، ومش بيغطي سوء الاستخدام.',
      'النقل والتركيب داخل المدينة مشمول.',
      'الفاتورة الضريبية بتتصدر بعد آخر دفعة.',
    ],
    exclusions: '',
    history: const [],
    versionStatus: 'approved',
    companyName: 'ورشة عمران',
    companyAddress: 'المنصورة — شارع الجمهورية',
    companyPhone1: '0100 000 0000',
    companyPhone2: '0111 111 1111',
    issuerName: 'م. أحمد',
  );
}

void main() {
  const itemsArg = String.fromEnvironment('QUOTE_ITEMS');
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  testWidgets('pdf $itemsArg', (tester) async {
    final n = int.parse(itemsArg);
    await tester.binding.setSurfaceSize(const Size(420, 6000));
    final keys = QuoteSheetKeys();
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
          const Sizes(width: 412, height: 844, scale: 1, textScale: 1),
        ),
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    await tester.pump();
    // الـPDF بيحتاج تصوير حقيقي لكل شريحة (toImage + PNG) والـPNG مش بيخلص
    // جوه الساعة الوهمية للتست، فالتصدير كله بيتشغّل في runAsync والفرايمات
    // بتتدار من تايمر حقيقي.
    Uint8List? bytes;
    final binding = tester.binding;
    await tester.runAsync(() async {
      final timer = Timer.periodic(const Duration(milliseconds: 5), (_) {
        if (binding.hasScheduledFrame) {
          binding.handleBeginFrame(null);
          binding.handleDrawFrame();
        }
      });
      try {
        bytes = await quotePdfBytes(
          ctx,
          _doc(n, bigAmount: 1234567),
          keys,
          footerStyle: const TextStyle(fontSize: 8),
        );
      } finally {
        timer.cancel();
      }
    });

    final dir = Directory('build/harness_reports/quote')
      ..createSync(recursive: true);
    File('${dir.path}/quote_$n.pdf').writeAsBytesSync(bytes!);
    // ignore: avoid_print
    print(
      'PDF DONE items=$n bytes=${bytes!.length} file=${dir.path}/quote_$n.pdf',
    );
  }, skip: itemsArg.isEmpty);
}
