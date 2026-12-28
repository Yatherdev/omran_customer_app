import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/presentation/features/auth/auth_ui.dart';
import 'package:omran/presentation/features/auth/login_screen.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';

void main() {
  testWidgets('Login screen renders mark, fields and CTA',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authFlagsProvider.overrideWith((ref) async => AuthFlags.fallback),
        ],
        child: MaterialApp(theme: buildAppTheme(const Sizes(width: 412, height: 844, scale: 1, textScale: 1)), home: const LoginScreen(), locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales),
      ),
    );
    await tester.pump();
    // الكوبي بقى من الـARB: العنوان سطرين، وزرار الدخول بنفس كلمة «تسجيل الدخول».
    expect(find.text('مرحبًا بعودتك'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsNWidgets(2));
    expect(find.byIcon(Icons.mail_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.text('إيميلك'), findsOneWidget);
    expect(find.text('نسيت كلمة السر؟'), findsOneWidget);
  });

  testWidgets('OmranMark paints at spec sizes', (WidgetTester tester) async {
    for (final size in [76.0, 96.0, 104.0, 112.0, 124.0]) {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: OmranMark(size: size)), locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales),
      );
      expect(find.byType(OmranMark), findsOneWidget);
    }
  });

  test('Arabic-Indic digit conversion', () {
    expect(toArabicDigits('01:42'), '٠١:٤٢');
  });
}
