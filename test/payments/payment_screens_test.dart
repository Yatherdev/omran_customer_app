// اختبارات الشاشات: صفحة مدفوعات الطلب، وقاعدة «عرض واحد = مفيش قايمة».
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';
import 'package:omran/presentation/features/quote/quote_offers_screen.dart';
import 'package:omran/presentation/features/quote/quote_history.dart';
import 'package:omran/l10n/app_localizations.dart';

OrderPaymentRow _pay({
  required String id,
  required String kind,
  required double amount,
  required String state,
  bool dueNow = false,
  int? percent = 30,
  String? rejectReason,
}) =>
    OrderPaymentRow(
      id: id,
      kind: kind,
      amountEgp: amount,
      percent: percent,
      state: state,
      rejectReason: rejectReason,
      dueNow: dueNow,
      dueAt: null,
      paidAt: null,
    );

QuoteHistoryRow _offer(String quoteId, String versionId, {bool current = true}) =>
    QuoteHistoryRow(
      quoteId: quoteId,
      versionId: versionId,
      offerNumber: 'OM-$versionId',
      roomName: 'أوضة نوم',
      versionNo: 1,
      status: 'sent',
      issuedAt: DateTime(2026, 12, 10),
      validUntil: null,
      total: 48200,
      isCurrent: current,
      cancelledReason: null,
    );

void main() {
  testWidgets('صفحة المدفوعات: الدفعة المستحقة فوق وكل الدفعات بحالتها',
      (tester) async {
    final rows = [
      _pay(
          id: 'p1',
          kind: 'deposit',
          amount: 19280,
          state: 'paid',
          percent: 40),
      _pay(
          id: 'p2',
          kind: 'making',
          amount: 14460,
          state: 'due',
          dueNow: true),
      _pay(id: 'p3', kind: 'delivery', amount: 14460, state: 'due'),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderPaymentsProvider('req-1').overrideWith((ref) async => rows),
        ],
        child: const MaterialApp(
          locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PaymentDueScreen(requestId: 'req-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // الدفعة المستحقة دلوقتي معروضة لوحدها فوق.
    // الدفعة المستحقة بقت أول عنصر جوه «الدفعات القادمة».
    expect(find.text('الدفعات القادمة'), findsOneWidget);
    expect(find.text('ارفع إثبات الدفع'), findsWidgets);
    expect(find.text('ارفع إثبات الدفع'), findsOneWidget);
    // والدفعات القادمة الجاية تحت.
    expect(find.text('الدفعات القادمة'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('دفعة التسليم'), 120);
    expect(find.text('دفعة التسليم'), findsOneWidget);
  });

  testWidgets('صفحة المدفوعات: دفعة مرفوضة بتظهر بسبب الرفض', (tester) async {
    final rows = [
      _pay(
          id: 'p2',
          kind: 'making',
          amount: 14460,
          state: 'rejected',
          dueNow: true,
          rejectReason: 'الصورة مش واضحة'),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderPaymentsProvider('req-1').overrideWith((ref) async => rows),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PaymentDueScreen(requestId: 'req-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('الصورة مش واضحة'), findsOneWidget);
  });

  testWidgets('صفحة المدفوعات: الاسترداد بيظهر بالمبلغ والسبب', (tester) async {
    final rows = [
      _pay(id: 'p1', kind: 'deposit', amount: 19280, state: 'paid'),
    ];
    const refunds = [
      OrderRefundRow(
        id: 'r1',
        paymentKind: 'deposit',
        amountEgp: 2000,
        reason: 'إلغاء بند من الطلب',
        createdAt: null,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderPaymentsProvider('req-1').overrideWith((ref) async => rows),
          requestRefundsProvider('req-1').overrideWith((ref) async => refunds),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PaymentDueScreen(requestId: 'req-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('استردادات'), 120);
    expect(find.text('استردادات'), findsOneWidget);
    expect(find.text('استرداد · الدفعة الأولى'), findsOneWidget);
    expect(find.text('إلغاء بند من الطلب'), findsOneWidget);
  });

  testWidgets('قايمة العروض: عرض واحد بيفتح العرض على طول', (tester) async {
    final router = GoRouter(
      initialLocation: '/offers',
      routes: [
        GoRoute(
          path: '/offers',
          builder: (_, __) => const QuoteOffersScreen(requestId: 'req-1'),
        ),
        GoRoute(
          path: '/quote/:versionId',
          builder: (_, state) =>
              Scaffold(body: Text('VIEW ${state.pathParameters['versionId']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quoteHistoryProvider('req-1')
              .overrideWith((ref) async => [_offer('q1', 'v1')]),
        ],
        child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('VIEW v1'), findsOneWidget);
    expect(find.text('عروض طلبك'), findsNothing);
  });

  testWidgets('قايمة العروض: أكتر من عرض = القايمة بتظهر', (tester) async {
    final router = GoRouter(
      initialLocation: '/offers',
      routes: [
        GoRoute(
          path: '/offers',
          builder: (_, __) => const QuoteOffersScreen(requestId: 'req-1'),
        ),
        GoRoute(
          path: '/quote/:versionId',
          builder: (_, state) =>
              Scaffold(body: Text('VIEW ${state.pathParameters['versionId']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quoteHistoryProvider('req-1').overrideWith(
              (ref) async => [_offer('q1', 'v1'), _offer('q2', 'v2')]),
        ],
        child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('عروض طلبك'), findsOneWidget);
    expect(find.textContaining('عروض'), findsWidgets);
    // مفيش كلام عن «عرض لكل أوضة»: الطلب بقى أوضة واحدة.
    expect(find.textContaining('لكل أوضة'), findsNothing);
    expect(find.text('VIEW v1'), findsNothing);
  });
}
