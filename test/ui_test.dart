import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/enums.dart';
import 'package:omran/presentation/component_gallery.dart';
import 'package:omran/presentation/presentation.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  group('Wordmark', () {
    testWidgets('renders wordmark text', (tester) async {
      await tester.pumpWidget(_wrap(const Wordmark()));
      expect(find.text('من وود للأثاث والتصنيع'), findsOneWidget);
    });

    testWidgets('hides endorsement when asked', (tester) async {
      await tester.pumpWidget(_wrap(const Wordmark(showEndorsement: false)));
      expect(find.text('من وود للأثاث والتصنيع'), findsNothing);
    });
  });

  group('AppIcon', () {
    testWidgets('renders at requested size', (tester) async {
      await tester.pumpWidget(_wrap(const AppIcon(size: 48)));
      final size = tester.getSize(find.byType(AppIcon));
      expect(size, const Size(48, 48));
    });
  });

  group('AppButton', () {
    for (final style in AppButtonStyle.values) {
      testWidgets('renders ${style.name} style', (tester) async {
        await tester.pumpWidget(
          _wrap(AppButton(label: 'ابدأ', style: style, onPressed: () {})),
        );
        expect(find.text('ابدأ'), findsOneWidget);
      });
    }

    testWidgets('disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppButton(label: 'ابدأ', onPressed: null)),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('AppChip', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(_wrap(const AppChip(label: 'مطلوب')));
      expect(find.text('مطلوب'), findsOneWidget);
    });
  });

  group('PhotoSlot', () {
    testWidgets('shows required badge and empty state', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const PhotoSlot(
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

  group('FactoryCard', () {
    testWidgets('renders name, tier and count', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const FactoryCard(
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

  group('ColorSwatchTile', () {
    testWidgets('renders name and code', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 200,
            child: ColorSwatchTile(name: 'جوز', code: 'NL-1126', priceTier: 2),
          ),
        ),
      );
      expect(find.text('جوز'), findsOneWidget);
      expect(find.text('NL-1126'), findsOneWidget);
    });
  });

  group('status chips', () {
    testWidgets('availability chip renders', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AvailabilityChip(status: AvailabilityStatus.availableInStock),
        ),
      );
      expect(find.text('في المخزن'), findsOneWidget);
    });

    testWidgets('feasibility chip renders', (tester) async {
      await tester.pumpWidget(
        _wrap(const FeasibilityChip(status: FeasibilityStatus.feasible)),
      );
      expect(find.text('ممكن تنفيذه'), findsOneWidget);
    });
  });

  group('OtpInput', () {
    testWidgets('accepts 6 digits and completes', (tester) async {
      String? code;
      await tester.pumpWidget(_wrap(OtpInput(onCompleted: (c) => code = c)));
      final fields = find.byType(TextField);
      for (var i = 0; i < 6; i++) {
        await tester.enterText(fields.at(i), '${i + 1}');
      }
      await tester.pump();
      expect(code, '123456');
    });
  });

  testWidgets('component gallery builds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const ComponentGallery()),
    );
    await tester.pumpAndSettle();
    expect(find.text('زر رئيسي'), findsOneWidget);
  });

  testWidgets('golden: core components', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                Wordmark(),
                SizedBox(height: 24),
                AppIcon(size: 64),
                SizedBox(height: 24),
                AppButton(label: 'ابدأ', onPressed: null),
                SizedBox(height: 12),
                AppButton(
                  label: 'زر فاتح',
                  style: AppButtonStyle.bright,
                  onPressed: null,
                ),
                SizedBox(height: 12),
                AppButton(
                  label: 'زر حدود',
                  style: AppButtonStyle.outline,
                  onPressed: null,
                ),
                SizedBox(height: 24),
                AppChip(label: 'متاح'),
                SizedBox(height: 24),
                FactoryCard(
                  name: 'مصنع النيل',
                  colorCount: 48,
                  priceTier: 2,
                  catalogYear: 2026,
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: 160,
                  child: ColorSwatchTile(name: 'جوز', code: 'NL-1126'),
                ),
                SizedBox(height: 12),
                PhotoSlot(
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
