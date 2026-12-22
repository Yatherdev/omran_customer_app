// صفحة المرحلة: صورها، ملاحظتها، تواريخها، ومسار التنفيذ — ومعاها الصور
// المرجعية على التليفون والتابلت.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/production_data.dart';
import 'package:omran/presentation/features/journey/stage_detail_screen.dart';

import '../support/fonts.dart';

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.data);
  final Map<String, dynamic> data;
  @override
  Future<Map<String, dynamic>> stages(String requestId) async => data;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Map<String, dynamic> _photo(String id) => <String, dynamic>{
  'id': id,
  'path': 'uid/r1/$id.jpg',
  'position': 1,
};

Map<String, dynamic> _data({bool withPhotos = true}) => <String, dynamic>{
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
      'photos': withPhotos
          ? <Map<String, dynamic>>[_photo('a'), _photo('b'), _photo('c')]
          : <Map<String, dynamic>>[],
    },
  ],
};

Widget _host({
  Size size = const Size(390, 844),
  bool withPhotos = true,
  String stage = 'manufacturing',
}) {
  return ProviderScope(
    overrides: [
      journeyRepositoryProvider.overrideWith(
        (ref) => _FakeJourney(_data(withPhotos: withPhotos)),
      ),
      realtimeClientProvider.overrideWithValue(null),
      stagePhotoUrlsProvider.overrideWith(
        (ref, args) async => withPhotos
            ? const <String>[
                'https://example.com/a.jpg',
                'https://example.com/b.jpg',
                'https://example.com/c.jpg',
              ]
            : const <String>[],
      ),
    ],
    child: MaterialApp(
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
    HttpOverrides.global = _TestImages();
  });

  testWidgets('صفحة المرحلة: الحالة والتاريخ والملاحظة والمسار', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('التصنيع'), findsWidgets);
    expect(find.textContaining('شغالة دلوقتي'), findsOneWidget);
    expect(find.textContaining('ملاحظة الورشة'), findsOneWidget);
    expect(find.textContaining('قص الخشب'), findsOneWidget);
    expect(find.text('مسار التنفيذ'), findsOneWidget);
    expect(find.textContaining('١ / ٣'), findsOneWidget);
  });

  testWidgets('مرحلة من غير صور: رسالة مصممة بدل فراغ', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(withPhotos: false));
    await tester.pumpAndSettle();

    expect(find.text('الورشة لسه ما رفعتش صور للمرحلة دي'), findsOneWidget);
    expect(find.textContaining('١ /'), findsNothing);
  });

  testWidgets('مرحلة خلصت بتفتح وبتبان صورها', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    // التصنيع متسجل والتشطيب متسجل كمان: التصنيع بقى «خلصت» ولسه بيفتح.
    final data = _data();
    (data['records'] as List).add(<String, dynamic>{
      'stage_key': 'finishing',
      'happened_on': '2027-01-10',
      'note': 'الدهان النهائي',
      'photos': <Map<String, dynamic>>[_photo('d')],
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(data)),
          realtimeClientProvider.overrideWithValue(null),
          stagePhotoUrlsProvider.overrideWith(
            (ref, args) async => const <String>[
              'https://example.com/a.jpg',
              'https://example.com/b.jpg',
              'https://example.com/c.jpg',
            ],
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
          ),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: StageDetailScreen(
                requestId: 'r1',
                stageKey: 'manufacturing',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('خلصت'), findsWidgets);
    expect(find.textContaining('١ / ٣'), findsOneWidget);
  });

  testWidgets('صورة مرجعية ٣٩٠', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/stage_detail_390.png'),
    );
  });

  testWidgets('صورة مرجعية تابلت', (tester) async {
    const size = Size(834, 1112);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_host(size: size));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/stage_detail_tablet.png'),
    );
  });
}

/// صور وهمية للجاليري: بيكسل واحد ملوّن عشان الـImage.network يرسم حاجة.
class _TestImages extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeClient();
}

class _FakeClient implements HttpClient {
  static final Uint8List _png = Uint8List.fromList(<int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0xB8,
    0x7A,
    0xF5,
    0x2A,
    0x00,
    0x03,
    0x04,
    0x02,
    0x00,
    0xB1,
    0xC4,
    0x2F,
    0x1A,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ]);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(_png);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this.bytes);
  final Uint8List bytes;
  @override
  Future<HttpClientResponse> close() async => _FakeResponse(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeResponse implements HttpClientResponse {
  _FakeResponse(this.bytes);
  final Uint8List bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(<List<int>>[bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
