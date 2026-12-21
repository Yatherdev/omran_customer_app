// صورة مرجعية لصفحة الدفعات (الاتجاه أ).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/payment_repository.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';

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

const rows = <OrderPaymentRow>[
  OrderPaymentRow(
      id: 'p1',
      kind: 'deposit',
      amountEgp: 2000,
      percent: 40,
      state: 'paid',
      rejectReason: null,
      dueNow: false,
      dueAt: null,
      paidAt: '2026-12-10'),
  OrderPaymentRow(
      id: 'p2',
      kind: 'making',
      amountEgp: 1500,
      percent: 30,
      state: 'due',
      rejectReason: null,
      dueNow: true,
      dueAt: null,
      paidAt: null),
  OrderPaymentRow(
      id: 'p3',
      kind: 'delivery',
      amountEgp: 1500,
      percent: 30,
      state: 'due',
      rejectReason: null,
      dueNow: false,
      dueAt: null,
      paidAt: null),
];

Widget _host({Size size = const Size(390, 844), double scale = 1}) =>
    ProviderScope(
      overrides: [
        orderPaymentsProvider('r1').overrideWith((ref) async => rows),
        requestRefundsProvider('r1')
            .overrideWith((ref) async => const <OrderRefundRow>[]),
        orderNumberProvider('r1').overrideWith((ref) async => 'OM-001164'),
        orderJourneyProvider('r1').overrideWith((ref) async => <String, dynamic>{
              'cost': <String, dynamic>{
                'total_egp': 5000,
                'paid_egp': 2000,
                'remaining_egp': 3000,
              },
            }),
      ],
      child: MaterialApp(
        theme: buildAppTheme(Sizes(
            width: size.width, height: size.height, scale: 1, textScale: scale)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: PaymentDueScreen(requestId: 'r1'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('صفحة الدفعات — الاتجاه أ', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/payment_due_screen.png'),
    );
  });

  for (final size in const [Size(360, 800), Size(320, 568)]) {
    testWidgets('صفحة الدفعات ${size.width.toInt()}', (tester) async {
      await _fonts();
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_host(size: size, scale: 1.3));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('ارفع إثبات الدفع'), findsOneWidget);
    });
  }
}
