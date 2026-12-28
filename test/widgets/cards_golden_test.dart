// صور مرجعية لكارتي الاختيار: كارت القسم وكارت المستوى، في الحالتين
// (مختار/مش مختار)، عشان توحيد الهيكل ما يغيّرش ولا بكسل.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/widgets/app_icons.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/app_level_card.dart';
import 'package:omran/widgets/app_section_card.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
          const Sizes(width: 412, height: 915, scale: 1, textScale: 1)),
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Material(
          color: AppColors.ground,
          child: Padding(padding: const EdgeInsets.all(12), child: child),
        ),
      ),
    );

void main() {
  testWidgets('level cards', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 220));
    await tester.pumpWidget(_host(Column(children: const [
      AppLevelCard(title: 'اقتصادي', caption: 'خشب MDF وتشطيب بسيط'),
      SizedBox(height: 10),
      AppLevelCard(
          title: 'متوازن', caption: 'خشب موسكي وتشطيب متوسط', selected: true),
    ])));
    await tester.pump();
    await expectLater(find.byType(Column).first,
        matchesGoldenFile('../goldens/level_cards.png'));
  });

  testWidgets('section cards', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 220));
    await tester.pumpWidget(_host(Row(children: const [
      Expanded(
        child: AppSectionCard(
            title: 'مطبخ',
            caption: 'أنا عايز مطبخ',
            icon: OmranIcons.kitchen),
      ),
      SizedBox(width: 8),
      Expanded(
        child: AppSectionCard(
            title: 'أوضة نوم',
            caption: 'غرفة رئيسية',
            icon: OmranIcons.bed,
            selected: true,
            badge: '١'),
      ),
    ])));
    await tester.pump();
    await expectLater(find.byType(Row).first,
        matchesGoldenFile('../goldens/section_cards.png'));
  });
}
