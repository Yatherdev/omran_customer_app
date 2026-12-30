import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';
import 'package:omran/presentation/features/payment/proof_screens.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

OrderPaymentRow _rejected() => OrderPaymentRow(
      id: 'p2',
      kind: 'making',
      amountEgp: 14460,
      percent: 30,
      state: 'rejected',
      rejectReason: 'الصورة مش واضحة',
      dueNow: true,
      dueAt: null,
      paidAt: null,
    );

Widget _app({required String lang}) => ProviderScope(
      overrides: [
        orderPaymentsProvider('req-1')
            .overrideWith((ref) async => [_rejected()]),
      ],
      child: MaterialApp.router(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          initialLocation: '/pay/req-1/due',
          routes: [
            GoRoute(
              path: '/pay/req-1/due',
              builder: (_, __) => const PaymentDueScreen(requestId: 'req-1'),
            ),
            GoRoute(
              path: '/pay/:requestId/proof',
              builder: (_, s) => PaymentProofScreen(
                requestId: s.pathParameters['requestId']!,
                paymentId: s.uri.queryParameters['payment'] ?? '',
              ),
            ),
          ],
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  for (final lang in <String>['ar', 'en']) {
    testWidgets('rejected instalment leads to a new proof, $lang',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_app(lang: lang));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));
      final upload = find.text(l10n.uploadAnotherProof);
      report.add('proof_$lang', 'button', 'found ${upload.evaluate().length}');
      expect(upload, findsWidgets);
      await tester.tap(upload.first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final onProof = find.byType(PaymentProofScreen).evaluate().isNotEmpty;
      report.add('proof_$lang', 'navigation', 'proof screen $onProof');
      expect(onProof, isTrue);
    });
  }

  testWidgets('cancelling the file picker sends nothing', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/image_picker'),
        (call) async => null);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        orderPaymentsProvider('req-1')
            .overrideWith((ref) async => [_rejected()]),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        home: const PaymentProofScreen(requestId: 'req-1', paymentId: 'p2'),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));
    final l10nPhoto = find.byIcon(Icons.add_a_photo_outlined);
    expect(l10nPhoto, findsWidgets);
    await tester.tap(l10nPhoto.first);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    // لسه مفيش صورة، فالزرار مش بيبعت حاجة.
    report.add('proof_cancel', 'state', 'screen still on ${l10n.uploadTransferImage}');
    expect(find.byType(PaymentProofScreen), findsOneWidget);
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/image_picker'), null);
  });

  tearDownAll(() => report.write('batch11_proof_flow'));
}
