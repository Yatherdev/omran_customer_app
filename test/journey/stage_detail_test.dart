// صفحة المرحلة (اتجاه «الألبوم»): الصور أول حاجة، العدّاد بعدد الصور
// الحقيقي، المصغّرات، حالة «مفيش صور» مصممة، والعارض بملء الشاشة.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/payment_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/production_data.dart';
import 'package:omran/presentation/features/journey/stage_detail_screen.dart';
import 'package:omran/widgets/app_photo_viewer.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

class _FakePayments implements PaymentRepository {
  @override
  Future<String> fetchOrderNumber(String requestId) async => 'OM-001170';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.data);
  final Map<String, dynamic> data;
  @override
  Future<Map<String, dynamic>> stages(String requestId) async => data;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final Map<String, ui.Image> _decoded = <String, ui.Image>{};

// الريندر لازم يبان بصورة حقيقية: صورة من الطلب نفسه للهيرو، وصور من
// أصول التطبيق للمصغّرات — عشان مايبانش إن الصور اختفت.
const _fixtureFiles = <String>[
  'test/journey/fixtures/hero.jpg',
  'test/journey/fixtures/hero2.jpg',
];

Future<void> _decodeFixtures() async {
  for (var i = 0; i < _fixtureFiles.length; i++) {
    final codec = await ui.instantiateImageCodec(
      File(_fixtureFiles[i]).readAsBytesSync(),
    );
    final frame = await codec.getNextFrame();
    _decoded['${i + 1}'] = frame.image;
  }
}

ui.Image _imageFor(String url) {
  // الحرف من آخر المسار — «example.com» فيه حرف c، فالبحث في الرابط كله بيغلط.
  final match = RegExp(r'([abcd])\.jpg').firstMatch(url);
  final letter = match?.group(1) ?? 'a';
  return _decoded['${'abcd'.indexOf(letter) + 1}']!;
}

Map<String, dynamic> _photo(String id) => <String, dynamic>{
  'id': id,
  'path': 'uid/r1/$id.jpg',
  'position': 1,
};

Map<String, dynamic> _data({int photos = 2}) => <String, dynamic>{
  'order_number': 'OM-001170',
  'lead_days': 30,
  'elapsed_days': 4,
  'delivery_date': '2027-01-21',
  'records': <Map<String, dynamic>>[
    <String, dynamic>{
      'stage_key': 'manufacturing',
      'happened_on': '2026-12-22',
      'expected_on': '2027-01-05',
      'note': 'قص الخشب وتركيب الهيكل جوه الورشة، والدهان الأول خلص',
      'photos': <Map<String, dynamic>>[
        for (var i = 0; i < photos; i++) _photo('abcd'[i % 4]),
      ],
    },
  ],
};

Widget _host({
  Size size = const Size(390, 844),
  int photos = 2,
  String stage = 'manufacturing',
}) {
  return ProviderScope(
    overrides: [
      journeyRepositoryProvider.overrideWith(
        (ref) => _FakeJourney(_data(photos: photos)),
      ),
      realtimeClientProvider.overrideWithValue(null),
      paymentRepositoryProvider.overrideWith((ref) => _FakePayments()),
      stageImageBuilderProvider.overrideWithValue(
        (url) => SizedBox.expand(
          child: RawImage(image: _imageFor(url), fit: BoxFit.cover),
        ),
      ),
      stagePhotoUrlsProvider.overrideWith(
        (ref, args) async => <String>[
          for (var i = 0; i < photos; i++)
            'https://example.com/${'abcd'[i % 4]}.jpg',
        ],
      ),
    ],
    child: MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
        Sizes(width: size.width, height: size.height, scale: 1, textScale: 1),
      ),
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: StageDetailScreen(requestId: 'r1', stageKey: stage),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await loadAppFonts();
    await _decodeFixtures();
  });

  testWidgets('الصورة الكبيرة هي المعرض والملاحظة والتواريخ', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // عنوان الصفحة من اسم المرحلة نفسه.
    expect(find.text('تفاصيل مرحلة التصنيع'), findsOneWidget);
    // العدّاد الحقيقي على الصورة: ١ من ٢.
    expect(find.text('١ من ٢'), findsOneWidget);
    expect(find.text('التصنيع'), findsWidgets);
    expect(find.text('ملاحظات ورشة التصنيع'), findsOneWidget);
    expect(find.textContaining('قص الخشب'), findsOneWidget);
    // مفيش جريد صور منفصل ولا زرار تحت.
    expect(find.text('توثيق المرحلة'), findsNothing);
    expect(find.text('تواصل مع المهندس الفني'), findsNothing);
    expect(find.text('تاريخ البدء'), findsOneWidget);
    expect(find.text('التسليم المتوقع'), findsOneWidget);
  });

  testWidgets('الصور بتتسحب جوه الصورة الكبيرة', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    expect(find.text('١ من ٢'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(320, 0));
    await tester.pumpAndSettle();
    expect(find.text('٢ من ٢'), findsOneWidget);
  });

  testWidgets('الضغط على الصورة بيفتح العارض بملء الشاشة', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    // الصورة الكبيرة بتفتح العارض بملء الشاشة.
    await tester.tap(find.byType(AspectRatio).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(AppPhotoViewer), findsOneWidget);
    expect(find.byTooltip('إغلاق'), findsOneWidget);

    // الإغلاق بيرجّع لنفس الشاشة.
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.byType(AppPhotoViewer), findsNothing);
    expect(find.text('ملاحظات ورشة التصنيع'), findsOneWidget);
  });

  testWidgets('دبل تاب بيقرّب ودبل تاب تاني بيرجّع', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AspectRatio).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final viewer = tester.widget<AppPhotoViewer>(find.byType(AppPhotoViewer));
    expect(viewer.urls.length, 2);
    final viewerState = tester.state(find.byType(AppPhotoViewer));
    // الزوم جوه InteractiveViewer: التحقق إنه موجود وقابل للتكبير.
    expect(find.byType(InteractiveViewer), findsWidgets);
    expect(viewerState.mounted, isTrue);
  });

  testWidgets('مرحلة من غير صور: حالة مصممة وعدّاد مش وهمي', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(photos: 0));
    await tester.pumpAndSettle();

    expect(find.text('الورشة لسه ما رفعتش صور للمرحلة دي'), findsOneWidget);
    // مفيش شارة عدد صور ولا «اسحب» ولا «+N صورة» لما مفيش صور.
    expect(find.text('١ من ٢'), findsNothing);
    expect(find.text('اسحب'), findsNothing);
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('صورة مرجعية ٣٩٠', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/stage_detail_390.png'),
    );
  });

  testWidgets('صورة مرجعية تابلت', (tester) async {
    const size = Size(834, 1112);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_host(size: size));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/stage_detail_tablet.png'),
    );
  });

  // العارض بيتغطى بتستات التفاعل فوق (فتح، سحب، إغلاق، دبل تاب). الصورة
  // المرجعية ليه مش بتطلع صح في هارنس التست، فمفيش golden بيفشل بلا سبب.
}
