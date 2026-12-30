// batch15: شاشة «الجديد في النسخة» — الشكل في اللغتين والاتجاهين على ٣٢٠
// و٣٩٠ و١٠٢٤، مع تكبير الخط ٢٫٠، والاستقرار على آخر فريم، والقفل مرة واحدة
// لكل نسخة.
//
// الصور ١:١ مش هنا: `toImage` على شجرة فيها SvgPicture بتحفظ الصورة وبتسيب
// العملية معلّقة (flutter_svg 2.3.0)، فالصور بتتولّد من
// test/harness/renders/whats_new_render_test.dart.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/core/whats_new.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/whats_new/whats_new_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

/// بيفتح الشاشة أول ما يتبني، زي السبراش ما بيعمله.
class _Host extends StatefulWidget {
  const _Host({required this.lang});

  final String lang;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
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

Widget _app({
  required String lang,
  required Size size,
  required double scale,
  bool animations = true,
  bool throughRoute = false,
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
        child: throughRoute
            ? _Host(lang: lang)
            : WhatsNewScreen(
                release: kWhatsNewReleases['1.0.0']!,
                languageCode: lang,
              ),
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

  // ١. الشبكة: ٣ عروض × لغتين × تكبيرين.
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
          final release = kWhatsNewReleases['1.0.0']!;
          final l10n = AppLocalizations.of(
              tester.element(find.byType(WhatsNewScreen).first));
          // الفحص الإيجابي: المحتوى نفسه على الشاشة، مش بس مفيش كراش.
          for (final p in release.points) {
            final t = p.text(lang);
            expect(find.textContaining(t.substring(0, 24)), findsWidgets,
                reason: 'سطر ناقص في $name');
          }
          expect(find.text(release.title(lang)), findsOneWidget);
          expect(find.text(release.version), findsOneWidget);
          expect(find.text(l10n.sysUpdateButton), findsOneWidget);
          expect(find.text(release.cta(lang)), findsOneWidget);
        });
      }
    }
  }

  // ٢. الاستقرار: كل حاجة على آخر فريم، وزرار الإغلاق بيسيب الشاشة.
  testWidgets('settles and closes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_app(
        lang: 'ar',
        size: const Size(390, 844),
        scale: 1,
        throughRoute: true));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final release = kWhatsNewReleases['1.0.0']!;
    expect(find.byType(WhatsNewScreen), findsOneWidget);
    for (final e in find
        .descendant(
            of: find.byType(WhatsNewScreen),
            matching: find.byType(FadeTransition))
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
    expect(find.byType(WhatsNewScreen), findsNothing);
  });

  // ٣. تقليل الحركة: الشاشة بتوصل على آخر فريم — مفيش أي FadeTransition
  // بتستنى، يعني مفيش حاجة بتتأخر عن العميل.
  testWidgets('reduce motion lands on the finished frame', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_app(
        lang: 'en', size: const Size(390, 844), scale: 1, animations: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(WhatsNewScreen), findsOneWidget);
    final fades = find.descendant(
        of: find.byType(WhatsNewScreen), matching: find.byType(FadeTransition));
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
    // قيمة بايظة في التخزين: بنعرض بدل ما نبلع.
    SharedPreferences.setMockInitialValues(<String, Object>{
      kWhatsNewSeenKey: 42,
    });
    expect(await store.shouldShow('1.0.0'), isTrue, reason: 'قراية فاشلة');
  });

  tearDownAll(() => report.write('batch15_whats_new'));
}
