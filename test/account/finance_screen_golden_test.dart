// صورة مرجعية لشاشة «حسابي المالي» (الاتجاه أ).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/presentation/features/finance/finance_screen.dart';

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

const _order = FinanceRequestRow(
  requestId: 'r1',
  orderNumber: 'OM-001164',
  status: 'active',
  titleAr: 'مطبخ',
  roomsCount: 1,
  totalEgp: 100000,
  paidEgp: 0,
  remainingEgp: 100000,
  dueNowEgp: 40000,
  dueNowCount: 1,
  nextDueKind: 'deposit',
);

FinanceSnapshot _snap({bool withPayments = false}) => FinanceSnapshot(
      contractedEgp: 100000,
      paidEgp: withPayments ? 40000 : 0,
      remainingEgp: withPayments ? 60000 : 100000,
      dueNowEgp: withPayments ? 0 : 40000,
      dueNowCount: withPayments ? 0 : 1,
      requests: const [_order],
      recentPayments: withPayments
          ? const [
              FinancePaymentRow(
                  paymentId: 'p1',
                  requestId: 'r1',
                  orderNumber: 'OM-001164',
                  kind: 'deposit',
                  amountEgp: 40000,
                  paidAt: '2026-12-20T10:00:00Z',
                  hasReceipt: true,
                  receiptNo: 'RC-01028'),
            ]
          : const <FinancePaymentRow>[],
      paymentsCount: withPayments ? 1 : 0,
      receiptsCount: withPayments ? 1 : 0,
    );

Widget _host({bool withPayments = false, Size size = const Size(390, 844), double scale = 1}) =>
    ProviderScope(
      overrides: [
        financeProvider
            .overrideWith((ref) async => _snap(withPayments: withPayments)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(Sizes(
            width: size.width, height: size.height, scale: 1, textScale: scale)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: FinanceScreen(),
          ),
        ),
      ),
    );

void main() {
  testWidgets('حسابي المالي — الاتجاه أ', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/finance_screen.png'),
    );
  });

  testWidgets('حسابي المالي — فيه مدفوعات', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(withPayments: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('RC-01028'), findsOneWidget);
  });

  for (final size in const [Size(360, 800), Size(320, 568)]) {
    testWidgets('حسابي المالي ${size.width.toInt()}', (tester) async {
      await _fonts();
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_host(size: size, scale: 1.3));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('إجمالي الطلب'), findsOneWidget);
    });
  }
}
