// شيت الاعتماد: العرض اللي من غير تقسيم دفعات مايسيبش العميل في طريق مسدود.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:omran/data/payment_repository.dart';
import 'package:omran/presentation/features/quote/quote_confirm_sheet.dart';
import 'package:omran/l10n/app_localizations.dart';

QuoteSnapshot _snapshot({
  int? first = 40,
  int? making = 30,
  int? delivery = 30,
}) =>
    QuoteSnapshot(
      offerId: 'v1',
      requestId: 'req-1',
      orderNumber: 'OM-1001',
      offerNumber: 'OM-1001',
      issuedAt: DateTime(2026, 12, 20),
      validUntil: null,
      expired: false,
      clientName: 'أحمد',
      clientPhone: '01000000000',
      category: 'مطبخ',
      subtotal: 48200,
      transport: 0,
      installation: 0,
      total: 48200,
      items: const <QuoteDocItem>[],
      payFirstPercent: first,
      payMakingPercent: making,
      payDeliveryPercent: delivery,
      payFirstEgp: 19280,
      payMakingEgp: 14460,
      payDeliveryEgp: 14460,
      depositPercent: 40,
      depositEgp: 19280,
      balanceEgp: 28920,
      termsAr: 'شروط التنفيذ',
      status: 'sent',
      versionStatus: 'sent',
    );

Widget _sheet(QuoteSnapshot snapshot) {
  // بدون تجديد توكن تلقائي: العميل هنا للشكل بس، والتايمرات بتفشّل التست.
  final client = SupabaseClient(
    'https://example.supabase.co',
    'anon',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: QuoteConfirmSheet(
          snapshot: snapshot,
          repository: PaymentRepository(client),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('عرض من غير تقسيم دفعات: بيقول السبب وبيفتح محادثة الفريق',
      (tester) async {
    await tester.pumpWidget(_sheet(_snapshot(first: null, making: null, delivery: null)));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('العرض لسه مش متقسم دفعات'),
      findsOneWidget,
    );
    expect(find.text('كلّم الفريق في المحادثة'), findsOneWidget);
  });

  testWidgets('نسب مش مظبوطة: بيقول إن النسب مش مظبوطة', (tester) async {
    await tester.pumpWidget(_sheet(_snapshot(first: 40, making: 30, delivery: 20)));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('نسب الدفعات في العرض مش مظبوطة'),
      findsOneWidget,
    );
    expect(find.text('كلّم الفريق في المحادثة'), findsOneWidget);
  });

  testWidgets('عرض مقسّم صح: مفيش تحذير تقسيم', (tester) async {
    await tester.pumpWidget(_sheet(_snapshot()));
    await tester.pumpAndSettle();

    expect(find.textContaining('مش متقسم دفعات'), findsNothing);
    expect(find.text('كلّم الفريق في المحادثة'), findsNothing);
  });
}
