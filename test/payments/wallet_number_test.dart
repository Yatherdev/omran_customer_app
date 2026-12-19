// رقم المحفظة اللي العميل بيحوّل عليه: مصدره app_config، وبيتعرض بأرقام
// لاتيني وبترتيب LTR (استثناء ADR 004) — سواء جا من الداتابيز أو من الثابت.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/core/workshop_info.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/transfer_screen.dart';
import 'package:omran/presentation/features/quote_doc/quote_document.dart';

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

Widget _host(Map<String, dynamic> cfg) => ProviderScope(
      overrides: [
        depositPaymentProvider('r1').overrideWith((ref) async => pay),
        publicConfigProvider.overrideWith((ref) async => cfg),
      ],
      child: MaterialApp(
        theme: buildAppTheme(
            const Sizes(width: 412, height: 915, scale: 1, textScale: 1.4)),
        debugShowCheckedModeBanner: false,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.4)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: TransferInstructionsScreen(
                requestId: 'r1', method: 'vodafone_cash'),
          ),
        ),
      ),
    );

void main() {
  _sealNumberTests();

  test('الثابت والتحويل بيرجّعوا نفس الـ١١ رقم', () {
    expect(WorkshopInfo.vodafoneCash, '٠١٥٠٧١١٦٣١٥');
    expect(arDigits('01507116315'), '٠١٥٠٧١١٦٣١٥');
    expect(WorkshopInfo.vodafoneCash.length, 11);
  });

  testWidgets('الرقم الظاهر مع config من الداتابيز', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(412, 1000));
    await tester.pumpWidget(_host(<String, dynamic>{
      'vodafone_number': '01507116315',
      'instapay_address': '01507116315',
    }));
    await tester.pumpAndSettle();
    expect(find.text('01507116315'), findsOneWidget);
    expect(find.text('٠١٥٠٧١١٦٣١٥'), findsNothing);
    // الرقم بيتكتب من الشمال لليمين جوه سياق عربي.
    final dir = tester.widget<Directionality>(
      find
          .ancestor(
            of: find.text('01507116315'),
            matching: find.byType(Directionality),
          )
          .first,
    );
    expect(dir.textDirection, TextDirection.ltr);
  });

  testWidgets('الرقم الظاهر من غير config (الثابت)', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(412, 1000));
    await tester.pumpWidget(_host(<String, dynamic>{}));
    await tester.pumpAndSettle();
    expect(find.text('01507116315'), findsOneWidget);
  });
}

// رقم الختم: بيشتغل مع صيغة الداتابيز (YY/NNN) وصيغة رقم الطلب (OM-001033-Q1).
void _sealNumberTests() {
  test('رقم الختم من صيغة الداتابيز', () {
    expect(quoteSealNoAr('26/001', DateTime(2026, 12, 16)), '٠٠١/٢٦');
  });

  test('رقم الختم من رقم الطلب', () {
    expect(quoteSealNoAr('OM-001033-Q1', DateTime(2026, 12, 16)), '٠٠١٠٣٣/٢٦');
  });

  test('رقم الختم من غير تاريخ', () {
    expect(quoteSealNoAr('OM-001033-Q1', null), '٠٠١٠٣٣/—');
  });

  test('رقم الختم فاضي', () {
    expect(quoteSealNoAr('', DateTime(2026, 12, 16)), '—');
  });
}
