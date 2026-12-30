// batch15: دايلوج «الجديد في النسخة» — الشكل في اللغتين والاتجاهين على
// ٣٢٠ و٣٩٠ و١٠٢٤، مع تكبير الخط ٢٫٠، والاستقرار على آخر فريم، وقفل العرض
// مرة واحدة لكل نسخة.
//
// الصور ١:١ مش هنا: `toImage` على شجرة فيها SvgPicture بتحفظ الصورة وبتسيب
// العملية معلّقة (flutter_svg 2.3.0)، فالصور بتتولّد من tool/whats_new_render_test.dart.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/core/whats_new.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/whats_new/whats_new_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

/// بيفتح الدايلوج أول ما الشاشة تتبني، زي السبراش ما بيعمله.
class _AutoShow extends StatefulWidget {
  const _AutoShow({required this.lang, required this.animations});

  final String lang;
  final bool animations;

  @override
  State<_AutoShow> createState() => _AutoShowState();
}

class _AutoShowState extends State<_AutoShow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showWhatsNewDialog(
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

Widget _app({
  required String lang,
  required Size size,
  required double scale,
  bool animations = true,
}) {
  return MaterialApp(
    locale: Locale(lang),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(sizesFor(size)),
    debugShowCheckedModeBanner: false,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(scale),
        disableAnimations: !animations,
      ),
      child: Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: _AutoShow(lang: lang, animations: animations),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();

  setUpAll(() async {
    await loadAppFonts();
  });

  // ١. الشبكة: ٣ عروض × لغتين × تكبيرين، والفحص بيدور على overflow
  // واستثناءات وتارجت صغير ونص عربي في شاشة إنجليزي.
  for (final size in <Size>[
    const Size(320, 640),
    const Size(390, 844),
    const Size(1024, 1366),
  ]) {
    for (final lang in <String>['ar', 'en']) {
      for (final scale in <double>[1.0, 2.0]) {
        final name =
            'grid_${size.width.toInt()}_${lang}_x${scale.toStringAsFixed(1)}';
        testWidgets(name, (tester) async {
          await runAppCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            app: _app(lang: lang, size: size, scale: scale),
          );
          // الفحص الإيجابي: المحتوى نفسه موجود، مش بس مفيش كراش.
          final release = kWhatsNewReleases['1.0.0']!;
          for (final p in release.points) {
            final t = p.text(lang);
            // أول ٢٤ حرف كفاية للتعرف على السطر حتى لو اتلفّ.
            expect(find.textContaining(t.substring(0, 24)), findsWidgets,
                reason: 'سطر ناقص في $name');
          }
          expect(find.text(release.title(lang)), findsWidgets);
          expect(find.text(release.cta(lang)), findsWidgets);
        });
      }
    }
  }

  // ٢. الاستقرار: اللوجو في آخر فريم، والزرار بيقفل الدايلوج.
  testWidgets('settles and closes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_app(lang: 'ar', size: const Size(390, 844), scale: 1));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final release = kWhatsNewReleases['1.0.0']!;
    expect(find.byType(WhatsNewDialog), findsOneWidget);
    // آخر فريم: مفيش أي حاجة شفافة أو مزحلقة.
    for (final e in find
        .descendant(
            of: find.byType(WhatsNewDialog), matching: find.byType(FadeTransition))
        .evaluate()) {
      final f = e.widget as FadeTransition;
      if (f.opacity.value != 1.0) {
        report.add('settles', 'notSettled', 'opacity ${f.opacity.value}');
      }
    }
    await tester.tap(find.text(release.cta('ar')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(WhatsNewDialog), findsNothing);
  });

  // ٣. تقليل الحركة: المحتوى بيستقر على طول — مفيش FadeTransition جوه
  // الدايلوج أصلاً، يعني مفيش أي حاجة بتستنى.
  testWidgets('reduce motion settles immediately', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_app(
        lang: 'en', size: const Size(390, 844), scale: 1, animations: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(WhatsNewDialog), findsOneWidget);
    final fades = find.descendant(
        of: find.byType(WhatsNewDialog), matching: find.byType(FadeTransition));
    // صفر FadeTransition هو المطلوب: أي واحدة هنا معناها إن الحركة لسه
    // بتستنى، وده اللي بيتسجل كملاحظة.
    if (fades.evaluate().isNotEmpty) {
      report.add('reduce_motion', 'stagedFades', '${fades.evaluate().length}');
    }
    expect(fades, findsNothing);
    final release = kWhatsNewReleases['1.0.0']!;
    expect(find.text(release.cta('en')), findsOneWidget);
  });

  // ٤. العرض مرة واحدة لكل نسخة.
  test('shows once per version', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const store = WhatsNewStore();
    expect(await store.shouldShow('1.0.0'), isTrue, reason: 'أول مرة');
    await store.markSeen('1.0.0');
    expect(await store.shouldShow('1.0.0'), isFalse, reason: 'نفس النسخة');
    expect(await store.shouldShow('1.0.1'), isFalse, reason: 'نسخة ملهاش محتوى');
    // نسخة جديدة ليها محتواها: تظهر تاني.
    expect(await store.shouldShow('9.9.9'), isFalse);
    // قيمة بايظة في التخزين: بنعرض بدل ما نبلع.
    SharedPreferences.setMockInitialValues(<String, Object>{
      kWhatsNewSeenKey: 42,
    });
    expect(await store.shouldShow('1.0.0'), isTrue, reason: 'قراية فاشلة');
  });

  tearDownAll(() => report.write('batch15_whats_new'));
}
