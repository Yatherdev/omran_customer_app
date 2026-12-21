// صورة مرجعية لشاشة الإيصالات.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/presentation/features/account/receipts_screen.dart';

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

FinanceSnapshot _snap(List<FinancePaymentRow> rows) => FinanceSnapshot(
      contractedEgp: 100000,
      paidEgp: 40000,
      remainingEgp: 60000,
      dueNowEgp: 0,
      dueNowCount: 0,
      requests: const <FinanceRequestRow>[],
      recentPayments: rows,
      paymentsCount: rows.length,
      receiptsCount: rows.length,
    );

Widget _host(List<FinancePaymentRow> rows,
        {Size size = const Size(390, 844), double scale = 1}) =>
    ProviderScope(
      overrides: [
        financeProvider.overrideWith((ref) async => _snap(rows)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(Sizes(
            width: size.width, height: size.height, scale: 1, textScale: scale)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: ReceiptsScreen(),
          ),
        ),
      ),
    );

const receipts = <FinancePaymentRow>[
  FinancePaymentRow(
      paymentId: 'p1',
      requestId: 'r1',
      orderNumber: 'OM-001164',
      kind: 'deposit',
      amountEgp: 40000,
      paidAt: '2026-12-20T10:00:00Z',
      hasReceipt: true,
      receiptNo: 'RC-01028'),
  FinancePaymentRow(
      paymentId: 'p2',
      requestId: 'r1',
      orderNumber: 'OM-001164',
      kind: 'making',
      amountEgp: 30000,
      paidAt: '2026-12-21T10:00:00Z',
      hasReceipt: true,
      receiptNo: 'RC-01029'),
];

void main() {
  testWidgets('شاشة الإيصالات', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(receipts));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/receipts_screen.png'),
    );
  });

  testWidgets('شاشة الإيصالات فاضية', (tester) async {
    await _fonts();
    await tester.binding.setSurfaceSize(const Size(360, 800));
    await tester.pumpWidget(_host(const <FinancePaymentRow>[]));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('لسه مفيش إيصالات'), findsOneWidget);
  });
}
