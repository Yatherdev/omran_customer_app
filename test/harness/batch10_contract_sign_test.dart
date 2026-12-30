import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/journey/order_contract_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

class _FakeJourney implements JourneyRepository {
  int signCalls = 0;
  String? signedName;
  String? device;

  @override
  Future<Map<String, dynamic>> contract(String requestId,
          {String? contractId}) async =>
      <String, dynamic>{
        'order_number': 'OM-001170',
        'customer_name': 'Yasmin Adel',
        'customer_phone': '01012345678',
        'contract': <String, dynamic>{
          'id': 'c1',
          'number': 'CT-OM-001170',
          'issued_at': '2026-12-20T10:00:00Z',
          'signed_at': null,
          'signature_name': null,
          'total_egp': 62000,
          'product_line': 'Kitchen',
          'lead_days': 45,
          'delivery_date': '2027-02-05',
          'warranty_months': 24,
          'replacement_days': 14,
          'terms': '١. نطاق العرض: يشمل البنود المكتوبة فيه فقط.',
          'lines': <Map<String, dynamic>>[],
          'payments': <Map<String, dynamic>>[],
        },
      };

  @override
  Future<void> signContract(String requestId, String name, String device,
      {String? contractId}) async {
    signCalls++;
    signedName = name;
    this.device = device;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _app({required String lang, required _FakeJourney journey}) =>
    ProviderScope(
      overrides: [
        realtimeClientProvider.overrideWithValue(null),
        journeyRepositoryProvider.overrideWith((ref) => journey),
      ],
      child: MaterialApp.router(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(initialLocation: '/', routes: [
          GoRoute(
              path: '/',
              builder: (_, __) => const OrderContractScreen(requestId: 'r1')),
          GoRoute(path: '/:rest*', builder: (_, __) => const SizedBox.shrink()),
        ]),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  for (final lang in <String>['ar', 'en']) {
    testWidgets('sign the contract, $lang', (tester) async {
      final journey = _FakeJourney();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_app(lang: lang, journey: journey));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));

      // زرار التوقيع في آخر الشاشة: بنوصله بالتمرير.
      final signButton = find.text(l10n.signContract);
      await tester.scrollUntilVisible(signButton, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(milliseconds: 200));

      // ١. اسم فاضي: الشيت بيفتح، والتأكيد بيرفض من غير ما يتبعت توقيع.
      await tester.tap(signButton.first);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final sheetField = find.byType(TextField);
      report.add('contract_$lang', 'sheet',
          'name field visible ${sheetField.evaluate().isNotEmpty}');
      await tester.tap(find.text(l10n.signContract).last);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('contract_$lang', 'empty_name',
          'sign calls ${journey.signCalls}');

      // ٢. اسم مكتوب: التوقيع بيتبعت بالاسم ده.
      if (sheetField.evaluate().isNotEmpty) {
        await tester.enterText(sheetField.first, 'Yasmin Adel');
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.text(l10n.signContract).last);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('contract_$lang', 'signed',
          'calls ${journey.signCalls}, name ${journey.signedName}');
    });
  }

  tearDownAll(() => report.write('batch10_contract_sign'));
}
