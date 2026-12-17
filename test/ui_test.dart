import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/buttons.dart';
import 'package:omran/widgets/common.dart';
import 'package:omran/widgets/inputs.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: buildAppTheme(const Sizes(width: 412, height: 844, scale: 1, textScale: 1)),
    home: Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  group('AppButton', () {
    for (final style in AppButtonStyle.values) {
      testWidgets('renders ${style.name} style', (tester) async {
        await tester.pumpWidget(
          _wrap(AppButton(label: 'ابدأ', style: style, onPressed: () {})),
        );
        expect(find.text('ابدأ'), findsOneWidget);
      });
    }

    testWidgets('disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppButton(label: 'ابدأ', onPressed: null)),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('AppChip', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(_wrap(const AppChip(label: 'مطلوب')));
      expect(find.text('مطلوب'), findsOneWidget);
    });
  });

  group('OtpInput', () {
    testWidgets('accepts 6 digits and completes', (tester) async {
      String? code;
      await tester.pumpWidget(_wrap(OtpInput(onCompleted: (c) => code = c)));
      final fields = find.byType(TextField);
      for (var i = 0; i < 6; i++) {
        await tester.enterText(fields.at(i), '${i + 1}');
      }
      await tester.pump();
      expect(code, '123456');
    });
  });

  testWidgets('golden: core components', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(const Sizes(width: 412, height: 844, scale: 1, textScale: 1)),
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                AppButton(label: 'ابدأ', onPressed: null),
                SizedBox(height: 12),
                AppButton(
                  label: 'زر فاتح',
                  style: AppButtonStyle.bright,
                  onPressed: null,
                ),
                SizedBox(height: 12),
                AppButton(
                  label: 'زر حدود',
                  style: AppButtonStyle.outline,
                  onPressed: null,
                ),
                SizedBox(height: 24),
                AppChip(label: 'متاح'),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/core_components.png'),
    );
  });
}
