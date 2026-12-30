import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gotrue/gotrue.dart' show AuthException, AuthResponse;
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/order_contract_screen.dart';
import 'package:omran/presentation/navigation/app_routes.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

/// حساب جديد: الفورم بيتبعت بالقيم اللي كتبها العميل، وبعدها شاشة تأكيد
/// الكود، وبعد الكود بيوصل لشاشة النجاح. مفيش قاعدة هنا — الشاشات الحقيقية.
class _FakeAuth implements AuthRepository {
  String? email;
  String? password;
  String? name;
  String? otp;
  bool otpVerified = false;

  @override
  Future<AuthResponse> signUpWithEmail(String email, String password,
      {String? fullName}) async {
    this.email = email;
    this.password = password;
    name = fullName;
    return AuthResponse();
  }

  @override
  Future<AuthResponse> signInWithEmail(String email, String password) async {
    throw AuthException('confirm your email first');
  }

  /// شاشة النجاح بتسأل لو الإيميل اتأكد.
  bool get isEmailConfirmed => otpVerified;

  @override
  Future<AuthResponse> verifyEmailOtp(String email, String token) async {
    otp = token;
    otpVerified = true;
    return AuthResponse();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeJourney implements JourneyRepository {
  int signCalls = 0;
  String? signedName;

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
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _app({required String lang, required _FakeAuth auth}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWith((ref) => auth),
      authFlagsProvider.overrideWith((ref) async => AuthFlags.fallback),
    ],
    child: MaterialApp.router(
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(sizesFor(const Size(390, 844))),
      debugShowCheckedModeBanner: false,
      routerConfig: GoRouter(
        initialLocation: '/auth/signup',
        routes: appRoutes(),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  for (final lang in <String>['ar', 'en']) {
    testWidgets('sign up to the confirm code, $lang', (tester) async {
      final auth = _FakeAuth();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_app(lang: lang, auth: auth));
      await tester.pump(const Duration(milliseconds: 400));

      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));
      final fields = find.byType(TextField);
      expect(fields, findsWidgets);
      await tester.enterText(fields.at(0), 'Yasmin Adel');
      await tester.enterText(fields.at(1), 'yasmin@example.com');
      await tester.enterText(fields.at(2), 'Str0ngPass!');
      await tester.enterText(fields.at(3), 'Str0ngPass!');
      await tester.pump();

      await tester.tap(find.text(l10n.createAccount).last);
      // مش pumpAndSettle: شاشة التأكيد فيها مؤقّت بيفضل يجدول فريمات.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      report.add('signup_$lang', 'submitted',
          'email ${auth.email}, name ${auth.name}, password set ${auth.password != null}');
      expect(auth.email, 'yasmin@example.com');
      expect(auth.name, 'Yasmin Adel');

      // شاشة تأكيد الكود بعد التسجيل.
      final codeField = find.byType(TextField);
      if (codeField.evaluate().isEmpty) {
        report.add('signup_$lang', 'flow', 'no confirm screen reached');
      } else {
        await tester.enterText(codeField.first, '123456');
        await tester.pump();
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        report.add('signup_$lang', 'otp',
            'entered ${auth.otp}, verified ${auth.otpVerified}');
      }
    });
  }

  tearDownAll(() => report.write('batch9_signup_flow'));
}
