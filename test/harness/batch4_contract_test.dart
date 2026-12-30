import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/app_failure.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/journey/order_contract_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

const _termsAr = '١. نطاق العرض: يشمل البنود المكتوبة فيه فقط.\n٢. الدفع: ٥٠٪ مقدم عند التعاقد.';
const _termsEn = '1. Scope: the offer covers the items written in it only.\n2. Payment: 50% on signing.';

/// عقد كامل موقّع — نفس شكل get_order_contract.
Map<String, dynamic> _full({bool signed = true}) => <String, dynamic>{
      'order_number': 'OM-001170',
      'customer_name': 'Yasmin Adel',
      'customer_phone': '01012345678',
      'contract': <String, dynamic>{
        'id': 'c1',
        'number': 'CT-OM-001170',
        'issued_at': '2026-12-20T10:00:00Z',
        'signed_at': signed ? '2026-12-21T12:00:00Z' : null,
        'signature_name': signed ? 'Yasmin Adel' : null,
        'total_egp': 62000,
        'product_line': 'Kitchen',
        'lead_days': 45,
        'delivery_date': '2027-02-05',
        'warranty_months': 24,
        'replacement_days': 14,
        'terms': _termsAr,
        'terms_en': _termsEn,
        'lines': <Map<String, dynamic>>[
          {'title': 'Base units', 'qty': 6, 'amount': 48000},
        ],
        'payments': <Map<String, dynamic>>[
          {'kind': 'deposit', 'percent': 40, 'amount_egp': 24800, 'state': 'paid'},
        ],
      },
    };

/// عقد لسه بيتجهّز: الحقول كلها null.
Map<String, dynamic> _shell() => <String, dynamic>{
      'order_number': 'OM-001149',
      'customer_name': 'Ahmed Yather',
      'customer_phone': '01507116315',
      'contract': <String, dynamic>{
        'id': null,
        'number': 'OM-001149',
        'issued_at': null,
        'signed_at': null,
        'total_egp': null,
        'product_line': null,
        'lead_days': null,
        'delivery_date': null,
        'warranty_months': null,
        'replacement_days': null,
        'terms': null,
        'payments': <dynamic>[],
      },
    };

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.onContract);
  final Future<Map<String, dynamic>> Function() onContract;
  @override
  Future<Map<String, dynamic>> contract(String requestId, {String? contractId}) =>
      onContract();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _app({
  required String lang,
  required Size size,
  required Future<Map<String, dynamic>> Function() contract,
}) {
  return ProviderScope(
    overrides: [
      realtimeClientProvider.overrideWithValue(null),
      journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(contract)),
    ],
    child: MaterialApp.router(
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(sizesFor(size)),
      debugShowCheckedModeBanner: false,
      routerConfig: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const OrderContractScreen(requestId: 'r1'),
          ),
          GoRoute(path: '/:rest*', builder: (_, __) => const SizedBox.shrink()),
        ],
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  final states = <String, Future<Map<String, dynamic>> Function()>{
    'signed': () async => _full(),
    'unsigned': () async => _full(signed: false),
    'shell': () async => _shell(),
    'loading': () => Completer<Map<String, dynamic>>().future,
    'error': () async => throw const AppFailure(
          kind: AppFailureKind.offline,
          message: 'مفيش اتصال',
          messageEn: 'No connection',
          code: 'offline',
        ),
  };

  for (final entry in states.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
        final name = 'contract_${entry.key}_${lang}_${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await runAppCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            // نص البنود نفسه جاي من الداتابيز، فمش نسخة واجهة.
            dataStrings: const <String>[_termsAr, _termsEn, 'Yasmin Adel'],
            app: _app(lang: lang, size: size, contract: entry.value),
          );
        });
      }
    }
  }

  // تأكيد إيجابي: العقد الإنجليزي بيطبع البنود الإنجليزية نفسها، مش بس
  // إن مفيش عربي — ده اللي بيحرس نص العقد اللي بيتطبع.
  for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
    testWidgets('english contract prints the english terms ${size.width.toInt()}',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_app(
        lang: 'en',
        size: size,
        contract: () async => _full(),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('the offer covers the items written in it only'),
          findsWidgets);
      expect(find.textContaining('نطاق العرض'), findsNothing);
    });
  }

  tearDownAll(() => report.write('batch4_contract'));
}
