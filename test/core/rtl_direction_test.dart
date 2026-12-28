import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/l10n/app_localizations.dart';

/// أيقونة الاتجاه لازم تكون من النوع اللي بيتقلب مع اتجاه النص. لو ما بتتقلبش،
/// شكلها بيفضل زي LTR فبتشاور في الاتجاه الغلط جوه واجهة عربية: شيفرون الكارت
/// بيقعد على الشمال وبيبص لليمين، وزر الرجوع بيبص للشمال.
void main() {
  const directional = <String, IconData>{
    'chevron_right — قدّام (صف/كارت)': Icons.chevron_right,
    'chevron_left — رجوع': Icons.chevron_left,
    'arrow_back — رجوع': Icons.arrow_back,
    'arrow_forward — قدّام': Icons.arrow_forward,
    'send_rounded — إرسال': Icons.send_rounded,
  };

  test('أيقونات الاتجاه بتتقلب مع اتجاه النص', () {
    directional.forEach((name, icon) {
      expect(icon.matchTextDirection, isTrue, reason: name);
    });
  });

  testWidgets('شيفرون الكارت في RTL بيترسم باتجاه RTL', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: Icon(Icons.chevron_right))),
      ),
    ));

    final rich = tester.widget<RichText>(find.descendant(
      of: find.byIcon(Icons.chevron_right),
      matching: find.byType(RichText),
    ));
    expect(rich.textDirection, TextDirection.rtl);
  });
}
