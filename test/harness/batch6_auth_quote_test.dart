import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/auth/forgot_screen.dart';
import 'package:omran/presentation/features/auth/login_screen.dart';
import 'package:omran/presentation/features/auth/signup_screen.dart';
import 'package:omran/presentation/features/quote/quote_history.dart';
import 'package:omran/presentation/features/quote/quote_offers_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

QuoteHistoryRow _offer({
  String quoteId = 'q1',
  String versionId = 'q1-v1',
  int versionNo = 1,
  String room = 'المطبخ',
  double total = 48200,
  String? confidence,
  bool current = true,
  String? cancelled,
}) =>
    QuoteHistoryRow(
      quoteId: quoteId,
      versionId: versionId,
      offerNumber: 'OM-$versionId',
      roomName: room,
      versionNo: versionNo,
      status: 'sent',
      issuedAt: DateTime(2026, 12, 10),
      validUntil: null,
      total: total,
      isCurrent: current,
      cancelledReason: cancelled,
      pricingConfidence: confidence,
    );

Widget _routerApp({
  required String lang,
  required Size size,
  required Widget screen,
  List<Override> overrides = const <Override>[],
}) =>
    ProviderScope(
      overrides: [
        authFlagsProvider.overrideWith((ref) async => AuthFlags.fallback),
        ...overrides,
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
            GoRoute(path: '/', builder: (_, __) => screen),
            GoRoute(path: '/:rest*', builder: (_, __) => const SizedBox.shrink()),
          ],
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  final screens = <String, Widget Function()>{
    'login': () => const LoginScreen(),
    'signup': () => const SignupScreen(),
    'forgot': () => const ForgotScreen(),
  };

  for (final entry in screens.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
        final name = '${entry.key}_${lang}_${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await runAppCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            app: _routerApp(
              lang: lang,
              size: size,
              screen: entry.value(),
            ),
          );
        });
      }
    }
  }

  final offerStates = <String, List<QuoteHistoryRow>>{
    'empty': <QuoteHistoryRow>[],
    'one': [_offer()],
    'many': [
      _offer(quoteId: 'q1', versionId: 'q1-v1', confidence: 'estimate', current: false),
      _offer(quoteId: 'q1', versionId: 'q1-v2', versionNo: 2, current: true, total: 1234567),
      _offer(quoteId: 'q2', versionId: 'q2-v1', room: 'أوضة نوم', total: 98000),
      _offer(quoteId: 'q3', versionId: 'q3-v1', room: 'سفرة', total: 0, cancelled: 'ملغي'),
    ],
  };

  for (final entry in offerStates.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
        final name = 'offers_${entry.key}_${lang}_${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await runAppCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            dataStrings: const <String>['المطبخ', 'أوضة نوم', 'سفرة', 'ملغي'],
            app: _routerApp(
              lang: lang,
              size: size,
              overrides: [
                quoteHistoryProvider('r1')
                    .overrideWith((ref) async => entry.value),
              ],
              screen: const QuoteOffersScreen(requestId: 'r1'),
            ),
          );
        });
      }
    }
  }

  tearDownAll(() => report.write('batch6_auth_quote'));
}
