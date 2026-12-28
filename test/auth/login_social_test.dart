// زر Google في شاشة الدخول بيتبع علم `get_auth_flags`.
//
// العلم بيتقري قبل تسجيل الدخول (من غير جلسة)، فأي سحب لإذن anon على الدالة
// بيرجّع الشاشة للقيم الافتراضية ويخفي الزر من غير ما حد ياخد باله.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/presentation/features/auth/login_screen.dart';
import 'package:omran/presentation/features/auth/signup_screen.dart';
import 'package:omran/presentation/features/auth/widgets/auth_buttons.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _host(Widget screen, AuthFlags flags) => ProviderScope(
  overrides: [authFlagsProvider.overrideWith((ref) async => flags)],
  child: MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(
      const Sizes(width: 412, height: 844, scale: 1, textScale: 1),
    ),
    debugShowCheckedModeBanner: false,
    home: screen,
  ),
);

void main() {
  testWidgets('العلم مفتوح: زر Google ظاهر في الدخول والتسجيل', (tester) async {
    const flags = AuthFlags(email: true, google: true);

    await tester.pumpWidget(_host(const LoginScreen(), flags));
    await tester.pump();
    expect(find.byType(AuthSocialButton), findsOneWidget);

    await tester.pumpWidget(_host(const SignupScreen(), flags));
    await tester.pump();
    expect(find.byType(AuthSocialButton), findsOneWidget);
  });

  testWidgets('العلم مقفول: مفيش زر Google', (tester) async {
    const flags = AuthFlags(email: true, google: false);

    await tester.pumpWidget(_host(const LoginScreen(), flags));
    await tester.pump();
    expect(find.byType(AuthSocialButton), findsNothing);

    await tester.pumpWidget(_host(const SignupScreen(), flags));
    await tester.pump();
    expect(find.byType(AuthSocialButton), findsNothing);
  });
}
