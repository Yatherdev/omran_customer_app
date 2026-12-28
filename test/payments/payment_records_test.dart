// الدفعات المسجلة: العميل لازم يشوف كل دفعة مع رقم عملية التحويل اللي
// كتبه وصورة الإثبات اللي رفعها، ويعرف المدفون والمتبقي.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

OrderPaymentRow _pay({
  required String id,
  required String kind,
  required double amount,
  required String state,
  bool dueNow = false,
  int? percent = 30,
  String? rejectReason,
  String? paidAt,
}) => OrderPaymentRow(
  id: id,
  kind: kind,
  amountEgp: amount,
  percent: percent,
  state: state,
  rejectReason: rejectReason,
  dueNow: dueNow,
  dueAt: null,
  paidAt: paidAt,
);

PaymentProofRow _proof({
  required String paymentId,
  String reference = '',
  String state = 'approved',
  String path = 'uid/req-1/proof.jpg',
  String rejectReason = '',
}) => PaymentProofRow(
  id: 'proof-$paymentId',
  paymentId: paymentId,
  storagePath: path,
  reference: reference,
  state: state,
  rejectReason: rejectReason,
  createdAt: '2026-12-20T10:00:00Z',
);

Widget _screen(
  List<OrderPaymentRow> rows,
  Map<String, List<PaymentProofRow>> proofs,
) {
  return ProviderScope(
    overrides: [
      orderPaymentsProvider('req-1').overrideWith((ref) async => rows),
      paymentProofsProvider('req-1').overrideWith((ref) async => proofs),
    ],
    child: const MaterialApp(home: PaymentDueScreen(requestId: 'req-1'), locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales),
  );
}

void main() {
  testWidgets('الدفعة المدفوعة بتظهر مع رقم العملية وصورة الإثبات', (
    tester,
  ) async {
    final rows = [
      _pay(
        id: 'p1',
        kind: 'deposit',
        amount: 19280,
        state: 'paid',
        paidAt: '2026-12-20T10:00:00Z',
      ),
      _pay(id: 'p2', kind: 'making', amount: 14460, state: 'due', dueNow: true),
      _pay(id: 'p3', kind: 'delivery', amount: 14460, state: 'due'),
    ];
    final proofs = {
      'p1': [_proof(paymentId: 'p1', reference: '7734129')],
    };

    await tester.pumpWidget(_screen(rows, proofs));
    await tester.pumpAndSettle();

    // القسم اللي كان ناقص: الدفعة المدفوعة ظاهرة تحت «الدفعات المسجلة».
    await tester.scrollUntilVisible(find.text('الدفعات المسجلة'), 120);
    expect(find.text('الدفعات المسجلة'), findsOneWidget);
    expect(find.text('الدفعة الأولى'), findsWidgets);
    // رقم عملية التحويل اللي العميل كتبه وقت الرفع.
    expect(find.text('7734129'), findsOneWidget);
    // والإثبات نفسه بيتفتح من الشاشة.
    expect(find.text('شوف صورة الإثبات'), findsOneWidget);
  });

  testWidgets('دفعة مسجلة من غير إثبات مابتعرزش سطر إثبات', (tester) async {
    final rows = [
      _pay(id: 'p1', kind: 'deposit', amount: 19280, state: 'paid'),
    ];

    await tester.pumpWidget(_screen(rows, const {}));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('الدفعات المسجلة'), 120);
    expect(find.text('الدفعات المسجلة'), findsOneWidget);
    // مفيش سطر رقم ولا زرار صورة لما مفيش إثبات مرفوع.
    expect(find.text('مفيش رقم متسجل'), findsNothing);
    expect(find.text('شوف صورة الإثبات'), findsNothing);
  });

  testWidgets('الإثبات المرفوض بيظهر سببه وزرار رفع تاني', (tester) async {
    final rows = [
      _pay(
        id: 'p2',
        kind: 'making',
        amount: 14460,
        state: 'rejected',
        dueNow: true,
        rejectReason: 'الصورة مش واضحة',
      ),
    ];
    final proofs = {
      'p2': [
        _proof(
          paymentId: 'p2',
          reference: '99120',
          state: 'rejected',
          rejectReason: 'الصورة مش واضحة',
        ),
      ],
    };

    await tester.pumpWidget(_screen(rows, proofs));
    await tester.pumpAndSettle();

    expect(find.textContaining('99120'), findsWidgets);
    expect(find.text('ارفع إثبات تاني'), findsOneWidget);
    expect(find.textContaining('الصورة مش واضحة'), findsWidgets);
  });

  testWidgets('الإثبات المنتظر بيتقال إنه بانتظار الورشة', (tester) async {
    final rows = [
      _pay(
        id: 'p2',
        kind: 'making',
        amount: 14460,
        state: 'under_review',
        dueNow: true,
      ),
    ];
    final proofs = {
      'p2': [_proof(paymentId: 'p2', reference: '5501', state: 'under_review')],
    };

    await tester.pumpWidget(_screen(rows, proofs));
    await tester.pumpAndSettle();

    expect(find.textContaining('بانتظار تأكيد الورشة'), findsWidgets);
    expect(find.text('شوف صورة الإثبات'), findsOneWidget);
  });
}
