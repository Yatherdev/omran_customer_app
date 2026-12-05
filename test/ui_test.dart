import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/ui/omran_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: buildOmranTheme(),
    home: Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  group('OmranWordmark', () {
    testWidgets('renders wordmark text', (tester) async {
      await tester.pumpWidget(_wrap(const OmranWordmark()));
      expect(find.text('من وود للأثاث والتصنيع'), findsOneWidget);
    });

    testWidgets('hides endorsement when asked', (tester) async {
      await tester.pumpWidget(
        _wrap(const OmranWordmark(showEndorsement: false)),
      );
      expect(find.text('من وود للأثاث والتصنيع'), findsNothing);
    });
  });

  group('OmranAppIcon', () {
    testWidgets('renders at requested size', (tester) async {
      await tester.pumpWidget(_wrap(const OmranAppIcon(size: 48)));
      final size = tester.getSize(find.byType(OmranAppIcon));
      expect(size, const Size(48, 48));
    });
  });

  group('OmranButton', () {
    for (final style in OmranButtonStyle.values) {
      testWidgets('renders ${style.name} style', (tester) async {
        await tester.pumpWidget(
          _wrap(OmranButton(label: 'ابدأ', style: style, onPressed: () {})),
        );
        expect(find.text('ابدأ'), findsOneWidget);
      });
    }

    testWidgets('disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(
        _wrap(const OmranButton(label: 'ابدأ', onPressed: null)),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('OmranChip', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(_wrap(const OmranChip(label: 'مطلوب')));
      expect(find.text('مطلوب'), findsOneWidget);
    });
  });

  group('OmranPhotoSlot', () {
    testWidgets('shows required badge and empty state', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const OmranPhotoSlot(
            label: 'شكل المطبخ العام',
            isRequired: true,
            photos: [],
          ),
        ),
      );
      expect(find.text('مطلوب'), findsOneWidget);
      expect(find.text('ارفع صورة'), findsOneWidget);
    });
  });

  group('OmranFactoryCard', () {
    testWidgets('renders name, tier and count', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const OmranFactoryCard(
            name: 'مصنع النيل',
            colorCount: 48,
            priceTier: 2,
            catalogYear: 2026,
          ),
        ),
      );
      expect(find.text('مصنع النيل'), findsOneWidget);
      expect(find.text('كتالوج 2026 · 48 لون'), findsOneWidget);
      expect(find.text('\$\$'), findsOneWidget);
    });
  });

  group('OmranColorSwatchTile', () {
    testWidgets('renders name and code', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 200,
            child: OmranColorSwatchTile(
              name: 'جوز',
              code: 'NL-1126',
              priceTier: 2,
            ),
          ),
        ),
      );
      expect(find.text('جوز'), findsOneWidget);
      expect(find.text('NL-1126'), findsOneWidget);
    });
  });

  testWidgets('golden: core components', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildOmranTheme(),
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                OmranWordmark(),
                SizedBox(height: 24),
                OmranAppIcon(size: 64),
                SizedBox(height: 24),
                OmranButton(label: 'ابدأ', onPressed: null),
                SizedBox(height: 12),
                OmranButton(
                  label: 'زر فاتح',
                  style: OmranButtonStyle.bright,
                  onPressed: null,
                ),
                SizedBox(height: 12),
                OmranButton(
                  label: 'زر حدود',
                  style: OmranButtonStyle.outline,
                  onPressed: null,
                ),
                SizedBox(height: 24),
                OmranChip(label: 'متاح'),
                SizedBox(height: 24),
                OmranFactoryCard(
                  name: 'مصنع النيل',
                  colorCount: 48,
                  priceTier: 2,
                  catalogYear: 2026,
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: 160,
                  child: OmranColorSwatchTile(name: 'جوز', code: 'NL-1126'),
                ),
                SizedBox(height: 12),
                OmranPhotoSlot(
                  label: 'شكل المطبخ العام',
                  isRequired: true,
                  photos: [],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/core_components.png'),
    );
  });
}
