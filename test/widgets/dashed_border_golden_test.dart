// صور مرجعية للإطار المتقطع: منطقة الرفع ومربع «ضيف صورة».
// كل واحد له مقاس شرطة مختلف، فالصور بتثبت إن الاتنين ما اتغيروش.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/app_drop_zone.dart';
import 'package:omran/widgets/app_thumb_strip.dart';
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
  testWidgets('drop zone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 160));
    await tester.pumpWidget(_host(const AppDropZone(
      label: 'ارفع صورة المكان',
      hint: 'صورة واحدة تكفي',
    )));
    await tester.pump();
    await expectLater(find.byType(AppDropZone),
        matchesGoldenFile('../goldens/drop_zone.png'));
  });

  testWidgets('add thumb', (tester) async {
    await tester.binding.setSurfaceSize(const Size(120, 120));
    await tester.pumpWidget(_host(const AppAddThumb()));
    await tester.pump();
    await expectLater(find.byType(AppAddThumb),
        matchesGoldenFile('../goldens/add_thumb.png'));
  });
}
