import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/widgets/hero_carousel.dart';
import 'package:omran/widgets/open_order_button.dart';
import 'package:omran/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all 19 hero photos are bundled', () async {
    for (int i = 1; i <= 19; i++) {
      final String name = i.toString().padLeft(2, '0');
      final ByteData data =
          await rootBundle.load('assets/images/hero/omran-card-$name.webp');
      expect(data.lengthInBytes, greaterThan(1000), reason: 'card $name');
    }
  });

  testWidgets('rotates to a different photo every 2.5 seconds', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(width: 390, height: 220, child: HeroCarousel()),
        ),
      ),
    );

    // فك تشفير الـ WebP بيحصل على الـ real event loop — بنحمّل الـ ١٩
    // صورة في الـ image cache الأول عشان precacheImage يخلص تحت الـ fake
    // async في اللوب اللي تحت.
    await tester.runAsync(() async {
      final BuildContext ctx = tester.element(find.byType(HeroCarousel));
      for (final String path in kHeroImages) {
        await precacheImage(AssetImage(path), ctx);
      }
    });
    await tester.pump();

    // الصورة الأخيرة في الشجرة هي الصورة الظاهرة.
    // cacheWidth بيلف الـ AssetImage في ResizeImage — بنفك الغلاف.
    String current() {
      final Image image = tester.widget<Image>(find.byType(Image).last);
      var provider = image.image;
      if (provider is ResizeImage) {
        provider = provider.imageProvider;
      }
      return (provider as AssetImage).assetName;
    }

    final List<String> seen = <String>[current()];
    for (int i = 0; i < 40; i++) {
      // الصورة بتتغير كل ~٤.٨ ثانية (وقفة ٤ + زوم ٠.٨). بنضخ فريمات ١٠٠ms لحد ما
      // تتغير — precacheImage ممكن ياخد فريم زيادة تحت الـ fake async.
      final String before = seen.last;
      bool changed = false;
      for (int j = 0; j < 200 && !changed; j++) {
        await tester.pump(const Duration(milliseconds: 100));
        changed = current() != before;
      }
      expect(changed, isTrue, reason: 'photo did not rotate in time (i=$i)');
      seen.add(current());
      expect(current(), isNot(before),
          reason: 'repeated the same photo twice');
    }
    expect(seen.toSet().length, greaterThan(5));

    // إتلاف الودجت ميسيبش تايمر شغال.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('زر الكاميرا يفتح ويقفل لوحده', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 56,
              child: OpenOrderButton(
                height: 56,
                color: const Color(0xFFC8742C),
                label: 'ابدأ طلب جديد',
                labelStyle: const TextStyle(color: Color(0xFFF5EFE6)),
                radius: BorderRadius.circular(16),
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    double widthNow() => tester
        .getSize(
          find
              .descendant(
                of: find.byType(OpenOrderButton),
                matching: find.byType(Container),
              )
              .first,
        )
        .width;

    await tester.pump();
    expect(widthNow(), 56); // قافل: دايرة قد ارتفاع الزر

    await tester.pump(const Duration(seconds: 2)); // الثانيتين خلصوا
    await tester.pump(const Duration(milliseconds: 1700)); // الفتح خلص
    expect(widthNow(), 360); // مفتوح بعرض البطاقة

    await tester.pump(const Duration(milliseconds: 900)); // الوقفة
    await tester.pump(const Duration(milliseconds: 1700)); // القفل خلص
    expect(widthNow(), 56); // رجع دايرة

    await tester.pumpWidget(const SizedBox());
  });
}
