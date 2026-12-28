// شيت «احجز معاينة» والكيبورد مفتوح: المحتوى بيتزحلق، والزرار بيوصل له.
//
// ده اللي كان بيكسر: الشيت كان Column جوه Padding، فلما الكيبورد يفتح
// (viewInsets.bottom) المساحة تقل والـColumn يتكسر بـoverflow.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/inspection_repository.dart';
import 'package:omran/presentation/features/requests/detail/inspection/inspection_card.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-ExtraBold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Black.ttf'],
  ]) {
    final loader = FontLoader(s[0]);
    loader.addFont(
      Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)),
    );
    await loader.load();
  }
  final iconFont = File(
    '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.view(iconFont.readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

final _insets = ValueNotifier<double>(0);

Widget _host(Size size, {double scale = 1}) => ProviderScope(
      overrides: [
        requestInspectionProvider('r1').overrideWith((ref) async => null),
      ],
      child: ValueListenableBuilder<double>(
        valueListenable: _insets,
        builder: (_, kb, __) => MaterialApp(
          locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(
            Sizes(width: size.width, height: size.height, scale: 1, textScale: scale),
          ),
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              viewInsets: EdgeInsets.only(bottom: kb),
            ),
            child: child!,
          ),
          home: Scaffold(
            backgroundColor: AppColors.page,
            body: SingleChildScrollView(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: InspectionCard(
                  requestId: 'r1',
                  request: const <String, dynamic>{
                    'status': 'submitted',
                    'needs_inspection': true,
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  for (final size in const [Size(390, 844), Size(320, 568)]) {
    for (final scale in const [1.0, 1.3]) {
      final w = size.width.toInt();
      testWidgets('معاينة $w @$scale — الكيبورد مفتوح', (tester) async {
        await _loadFonts();
        _insets.value = 0;
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(_host(size, scale: scale));
        await tester.pumpAndSettle();
        await tester.tap(find.text('احجز معاينة'));
        await tester.pumpAndSettle();
        // الميعاد التاني: بيظهر صف التاريخ والوقت.
        await tester.tap(find.text('ميعاد تاني'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // الكيبورد بيغطي ٣٠٠ تحت.
        _insets.value = 300;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // الزرار لسه بيوصل له بالسحب.
        await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('أكد المعاينة').hitTestable(), findsOneWidget);

        // ومن غير كيبورد الشيت زي ما هو.
        _insets.value = 0;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('احجز معاينة'), findsWidgets);
      });
    }
  }
}
