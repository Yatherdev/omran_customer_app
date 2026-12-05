import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/auth/welcome_screen.dart';
import 'package:omran/presentation/theme/app_theme.dart';

void main() {
  testWidgets('Welcome screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const WelcomeScreen()),
    );
    expect(find.text('اعرف التكلفة'), findsOneWidget);
    expect(find.text('ابدأ'), findsOneWidget);
    expect(find.text('عندي حساب'), findsOneWidget);
  });
}
