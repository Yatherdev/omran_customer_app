// صف خانات كود التحقق: على ٣٩٠ الخانة ٤١٫٥ زي التصميم بالظبط، وعلى ٣٢٠
// الصف بيوصل بالخانات كلها من غير overflow (الكارت هناك أضيق من ٢٩٦٫٥).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/auth/widgets/auth_otp.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
  ]) {
    final loader = FontLoader(s[0]);
    loader.addFont(
      Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

Widget _host(double width, TextEditingController controller) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
        const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
      ),
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: AuthOtpRow(controller: controller),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('٣٩٠: الخانة ٤١٫٥ والصف ٢٩٦٫٥', (tester) async {
    await _loadFonts();
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(350, controller));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    final cells = find.descendant(
      of: find.byType(AuthOtpRow),
      matching: find.byType(GestureDetector),
    );
    expect(cells, findsNWidgets(6));
    for (final element in cells.evaluate()) {
      expect(tester.getSize(find.byWidget(element.widget)).width, 41.5);
    }
  });

  testWidgets('٣٢٠: الست خانات بيدخلوا من غير overflow', (tester) async {
    await _loadFonts();
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(280, controller));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    final cells = find.descendant(
      of: find.byType(AuthOtpRow),
      matching: find.byType(GestureDetector),
    );
    expect(cells, findsNWidgets(6));
    var total = 0.0;
    for (final element in cells.evaluate()) {
      total += tester.getSize(find.byWidget(element.widget)).width;
    }
    // ٥ مسافات × ٩٫٥ = ٤٧٫٥، والباقي للخانات.
    expect(total, lessThanOrEqualTo(280 - 47.5));
  });
}
