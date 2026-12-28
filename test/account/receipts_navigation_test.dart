// الضغط على صف إيصال بيفتح إيصال نفس الصف — بنفس رقم الإيصال.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../support/fonts.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/data/receipt_repository.dart';
import 'package:omran/presentation/features/account/receipts_screen.dart';
import 'package:omran/presentation/features/payment/receipt_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

PaymentReceipt _receipt(String no, String paymentId) => PaymentReceipt(
      receiptNo: no,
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

FinanceSnapshot _snap() => const FinanceSnapshot(
      contractedEgp: 100000,
      paidEgp: 70000,
      remainingEgp: 30000,
      dueNowEgp: 0,
      dueNowCount: 0,
      requests: <FinanceRequestRow>[],
      recentPayments: [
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
      ],
      paymentsCount: 2,
      receiptsCount: 2,
    );

void main() {
  testWidgets('الضغط على صف RC-01029 بيفتح إيصال RC-01029', (tester) async {
    await loadAppFonts();
    final router = GoRouter(
      initialLocation: '/account/receipts',
      routes: [
        GoRoute(
          path: '/account/receipts',
          builder: (_, __) => const ReceiptsScreen(),
        ),
        GoRoute(
          path: '/payment/:paymentId/receipt',
          builder: (_, state) => ReceiptScreen(
            paymentId: state.pathParameters['paymentId']!,
          ),
        ),
      ],
    );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeProvider.overrideWith((ref) async => _snap()),
          receiptProvider('p1').overrideWith((ref) async => _receipt('RC-01028', 'p1')),
          receiptProvider('p2').overrideWith((ref) async => _receipt('RC-01029', 'p2')),
        ],
        child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(
              const Sizes(width: 390, height: 844, scale: 1, textScale: 1)),
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // في القائمة الاتنين.
    expect(find.text('RC-01028'), findsNothing);
    expect(find.text('دفعة التصنيع'), findsOneWidget);

    await tester.tap(find.text('دفعة التصنيع'));
    await tester.pumpAndSettle();

    // فتحنا إيصال p2 تحديدًا — الرقم اللي في الشاشة هو رقم الصف اللي ضغطنا عليه.
    // (بيظهر مرتين: في شاشة الإيصال وفي ورقة A4 اللي بتتصوّر PDF.)
    expect(find.text('RC-01029'), findsWidgets);
    expect(find.text('RC-01028'), findsNothing);
    expect(find.text('دفعة التصنيع'), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/receipts_nav_receipt.png'),
    );
  });
}
