import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/presentation/features/auth_v2/auth_ui.dart';
import 'package:omran/presentation/features/auth_v2/login_screen.dart';
import 'package:omran/presentation/theme/app_theme.dart';

void main() {
  testWidgets('Login screen renders mark, fields and CTA',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authFlagsProvider.overrideWith((ref) async => AuthFlags.fallback),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const LoginScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('مرحبًا بعودتك!'), findsOneWidget);
    expect(find.text('دخول'), findsOneWidget);
    expect(find.text('الإيميل'), findsOneWidget);
    expect(find.text('الباسورد'), findsNWidgets(2)); // label + hint
    expect(find.text('موبايل'), findsOneWidget);
    expect(find.text('قريبًا'), findsOneWidget);
  });

  testWidgets('OmranMark paints at spec sizes', (WidgetTester tester) async {
    for (final size in [76.0, 96.0, 104.0, 112.0, 124.0]) {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: OmranMark(size: size))),
      );
      expect(find.byType(OmranMark), findsOneWidget);
    }
  });

  test('Arabic-Indic digit conversion', () {
    expect(toArabicDigits('01:42'), '٠١:٤٢');
  });
}
