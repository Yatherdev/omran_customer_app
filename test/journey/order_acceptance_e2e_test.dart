// قبول الطلب من أول لآخره: عرض سعر ← اعتماد ← دفعات مسجلة بإثباتها ورقمها.
//
// الشاشات الحقيقية، والبيانات وهمية بنفس شكل اللي جاي من القاعدة. الاختبار
// بيثبت إن الاعتماد بينده submit_order فعلًا (الطلب بيتحرك)، وإن الدفعة
// المدفوعة بترجع تظهر للعميل برقم التحويل وصورة الإثبات.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';
import 'package:omran/presentation/features/quote/quote_approved_screen.dart';
import 'package:omran/presentation/features/quote/quote_document.dart';
import 'package:omran/presentation/features/quote/quote_view_data.dart';
import 'package:omran/presentation/features/quote/quote_view_screen.dart';
import 'package:omran/presentation/features/payment/transfer_screen.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

/// دفعات وهمية: بتسجّل إن submit_order اتنادى وبترجّع نتيجة الاعتماد.
class _FakePayments implements PaymentRepository {
  int submitCalls = 0;
  String? lastMethod;
  bool? lastTerms;

  @override
  Future<SubmitOrderResult> submitOrder({
    required String versionId,
    required String method,
    required bool terms,
  }) async {
    submitCalls++;
    lastMethod = method;
    lastTerms = terms;
    return const SubmitOrderResult(
      orderId: 'r1',
      paymentId: 'p1',
      deposit: 18600,
      balance: 43400,
      method: 'vodafone_cash',
      idempotent: false,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _doc = QuoteDocumentData(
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
    QuoteDocLine(title: 'كنبة ٣ مقاعد', basisLine: 'قماش + خشب زان', amount: 62000),
  ],
  materials: <QuoteDocMaterial>[],
  total: 62000,
  depositPercent: 30,
  depositEgp: 18600,
  balanceEgp: 43400,
  vatNote: '',
  terms: <String>['الدفع على ٣ دفعات'],
  exclusions: '',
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

const _snapshot = QuoteSnapshot(
  offerId: 'v1',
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
      lineTotal: 62000,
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

void main() {
  // خطوط التطبيق الحقيقية: من غيرها النص العربي بيتقاس بخط الاختبار العريض،
  // فرأس مستند العرض بيطلع overflow وهمي مش موجود في الشاشة الحقيقية.
  setUpAll(loadAppFonts);

  testWidgets('اعتماد العرض بينده submit_order والطلب بيتحرك', (tester) async {
    final payments = _FakePayments();
    final router = GoRouter(
      initialLocation: '/quote/v1',
      routes: [
        GoRoute(
          path: '/quote/:versionId',
          builder: (_, state) =>
              QuoteViewScreen(versionId: state.pathParameters['versionId']!),
        ),
        GoRoute(
          path: '/pay/:requestId/vodafone',
          builder: (_, state) => TransferInstructionsScreen(
            requestId: state.pathParameters['requestId']!,
            method: 'vodafone_cash',
            afterUploadVersion:
                state.uri.queryParameters['next'] == 'approved'
                    ? state.uri.queryParameters['version']
                    : null,
          ),
        ),
        GoRoute(
          path: '/quote/:versionId/approved',
          builder: (_, state) => QuoteApprovedScreen(
            versionId: state.pathParameters['versionId']!,
            result: state.extra as SubmitOrderResult?,
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quoteViewProvider('v1').overrideWith(
            (ref) async =>
                const QuoteViewData(doc: _doc, snapshot: _snapshot, index: 1, count: 1),
          ),
          paymentRepositoryProvider.overrideWithValue(payments),
          realtimeClientProvider.overrideWithValue(null),
          myDuePaymentsProvider.overrideWith(
            (ref) async => <String, DuePayment>{
              'r1': const DuePayment(requestId: 'r1', count: 1, totalEgp: 18600),
            },
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // الاعتماد بيفتح شيت التأكيد.
    await tester.tap(find.text('اعتماد العرض'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد الطلب'), findsOneWidget);

    // الموافقة على الشروط ثم الدفع: نفس المسار اللي بيستخدمه العميل.
    final terms = find.text('أوافق على شروط التنفيذ والاستبدال');
    await tester.ensureVisible(terms);
    await tester.tap(terms);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_box), findsOneWidget);
    final pay = find.text('ادفع الدفعة الأولى وابدأ التنفيذ');
    await tester.ensureVisible(pay);
    await tester.tap(pay);
    await tester.pumpAndSettle();

    expect(payments.submitCalls, 1);
    expect(payments.lastTerms, isTrue);
    expect(payments.lastMethod, 'vodafone_cash');
    // والطلب مش واقف: التحويل بيروح لتعليمات التحويل عشان الإثبات،
    // وشاشة «تم اعتماد عرضك» بتتفتح بعد ما الإثبات يترفع.
    expect(find.byType(TransferInstructionsScreen), findsOneWidget);
  });

  testWidgets('الدفعة المدفوعة بترجع للعميل برقمها وصورة إثباتها', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderPaymentsProvider('r1').overrideWith(
            (ref) async => const <OrderPaymentRow>[
              OrderPaymentRow(
                id: 'p1',
                kind: 'deposit',
                amountEgp: 18600,
                percent: 30,
                state: 'paid',
                rejectReason: null,
                dueNow: false,
                dueAt: null,
                paidAt: '2026-12-21T09:30:00Z',
              ),
              OrderPaymentRow(
                id: 'p2',
                kind: 'making',
                amountEgp: 24800,
                percent: 40,
                state: 'due',
                rejectReason: null,
                dueNow: true,
                dueAt: null,
                paidAt: null,
              ),
            ],
          ),
          paymentProofsProvider('r1').overrideWith(
            (ref) async => <String, List<PaymentProofRow>>{
              'p1': const <PaymentProofRow>[
                PaymentProofRow(
                  id: 'proof-1',
                  paymentId: 'p1',
                  storagePath: 'uid/r1/proof.jpg',
                  reference: '7734129',
                  state: 'approved',
                  rejectReason: '',
                  createdAt: '2026-12-21T09:25:00Z',
                ),
              ],
            },
          ),
          realtimeClientProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(home: PaymentDueScreen(requestId: 'r1'), locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales),
      ),
    );
    await tester.pumpAndSettle();

    // الدفعة المستحقة دلوقتي هي التصنيع، والمقدم المدفوع تحت مع إثباته.
    // الدفعة المستحقة بقت أول عنصر جوه «الدفعات القادمة» بلغة الصفحة.
    expect(find.text('ارفع إثبات الدفع'), findsWidgets);
    await tester.scrollUntilVisible(find.text('الدفعات المسجلة'), 140);
    expect(find.text('7734129'), findsOneWidget);
    expect(find.text('شوف صورة الإثبات'), findsOneWidget);
  });
}
