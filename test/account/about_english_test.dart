// الشاشات الثابتة (عن عمران، فهرس الصفحات القانونية، عنوان عرض السعر) لازم
// تطلع بلغة الواجهة، والعربي يفضل زي ما هو بالحرف.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/screen_labels.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/account/about_view.dart';

Widget host(Locale locale, Widget child) => MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

Widget about() => AboutOmranView(
      address: 'شارع الجلاء',
      phones: '01000000000',
      hours: 'من ١٠ لـ ٨',
      version: '1.0.0',
      onPrivacy: () {},
      onTerms: () {},
      onReplacement: () {},
    );

void main() {
  testWidgets('شاشة عن عمران بالإنجليزي', (tester) async {
    await tester.pumpWidget(host(const Locale('en'), about()));
    expect(find.text('Omran'), findsOneWidget);
    expect(find.text('Furniture and manufacturing from Omran'), findsOneWidget);
    expect(find.text('Company details'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
  });

  testWidgets('شاشة عن عمران بالعربي زي ما هي', (tester) async {
    await tester.pumpWidget(host(const Locale('ar'), about()));
    expect(find.text('عمران'), findsOneWidget);
    expect(find.text('من عمران للأثاث والتصنيع'), findsOneWidget);
    expect(find.text('بيانات الشركة'), findsOneWidget);
  });

  test('عدد الأقسام بلغتين', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(sectionsCountLabel(ar, 5), '5 أقسام');
    expect(sectionsCountLabel(en, 5), '5 sections');
    expect(sectionsCountLabel(en, 1), '1 section');
    expect(aboutTagline(ar), 'من عمران للأثاث والتصنيع');
    expect(quoteUnavailableTitle(en), 'The offer is not available right now');
    expect(quoteUnavailableTitle(ar), 'العرض مش متاح دلوقتي');
  });
}
