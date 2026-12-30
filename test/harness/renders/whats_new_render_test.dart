// بيولّد صور دايلوج «الجديد في النسخة» ١:١، صورة واحدة في كل تشغيل:
//
//   flutter test test/harness/renders/whats_new_render_test.dart --dart-define=SHOT=390_ar_start
//
// في التشغيل العادي للهارنس الاختبار ده بيتخطى (SHOT فاضي)، والسبب حقيقي: `toImage` على شجرة فيها
// `SvgPicture` بتحفظ الصورة صح وبعدها بتسيب عملية التست معلّقة (flutter_svg
// 2.3.0 مع flutter_test)، فأكتر من صورة في نفس التشغيل مش ممكن. الفحوصات
// نفسها في test/harness/batch15_whats_new_test.dart وبتشتغل عادي.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/core/whats_new.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/whats_new/whats_new_screen.dart';

import '../../support/fonts.dart';

class _AutoShow extends StatefulWidget {
  const _AutoShow({required this.lang});
  final String lang;
  @override
  State<_AutoShow> createState() => _AutoShowState();
}

class _AutoShowState extends State<_AutoShow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showWhatsNewScreen(
        context,
        release: kWhatsNewReleases['1.0.0']!,
        languageCode: widget.lang,
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.page,
        body: SizedBox.expand(),
      );
}

void main() {
  const shot = String.fromEnvironment('SHOT');
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  testWidgets('shot $shot', (tester) async {
    final parts = shot.split('_');
    final w = double.parse(parts[0]);
    final lang = parts[1];
    final state = parts[2];
    final scale =
        parts.length > 3 ? double.parse(parts[3].substring(1)) : 1.0;
    final size = Size(w, w == 390 ? 844 : 640);
    await tester.binding.setSurfaceSize(size);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
            Sizes(width: size.width, height: size.height, scale: 1, textScale: 1)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(
              size: size, textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: _AutoShow(lang: lang),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(Duration(
        milliseconds: switch (state) {
      'start' => 80,
      'middle' => 620,
      _ => 1800,
    }));
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/harness_reports/renders/whats_new')
      ..createSync(recursive: true);
    File('${dir.path}/$shot.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
    // ignore: avoid_print
    print('SHOT DONE $shot');
  }, skip: shot.isEmpty);
}
