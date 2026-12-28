import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/app_button.dart';
import 'package:omran/widgets/app_chip.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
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
    testWidgets('renders primary style', (tester) async {
      await tester.pumpWidget(
        _wrap(AppButton(label: 'ابدأ', onPressed: () {})),
      );
      expect(find.text('ابدأ'), findsOneWidget);
    });

    testWidgets('disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppButton(label: 'ابدأ', onPressed: null)),
      );
      final ink = tester.widget<InkWell>(find.byType(InkWell));
      expect(ink.onTap, isNull);
    });

    testWidgets('secondary renders', (tester) async {
      await tester.pumpWidget(
        _wrap(AppButtonSecondary(label: 'ثانوي', onPressed: () {})),
      );
      expect(find.text('ثانوي'), findsOneWidget);
    });
  });

  group('AppChip', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(_wrap(const AppChip(label: 'مطلوب')));
      expect(find.text('مطلوب'), findsOneWidget);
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
                AppButtonSecondary(label: 'ثانوي', onPressed: null),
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
