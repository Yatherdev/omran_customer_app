// شاشة التنفيذ: المدة بلغة مفهومة، المرحلة الحالية واضحة، والمراحل بتفتح
// صفحتها. وفيها الصور المرجعية على التليفون والتابلت.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/delivery_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/presentation/features/journey/order_production_screen.dart';
import 'package:omran/presentation/features/journey/production_data.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.data);
  final Map<String, dynamic> data;
  @override
  Future<Map<String, dynamic>> stages(String requestId) async => data;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeRequests implements RequestRepository {
  _FakeRequests(this.status);
  final String status;
  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      <String, dynamic>{'id': id, 'status': status};
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final Map<String, ui.Image> _decoded = <String, ui.Image>{};

Future<void> _decodeFixtures() async {
  const files = <String>[
    'test/journey/fixtures/hero.jpg',
    'test/journey/fixtures/hero2.jpg',
  ];
  for (var i = 0; i < files.length; i++) {
    final codec = await ui.instantiateImageCodec(
      File(files[i]).readAsBytesSync(),
    );
    final frame = await codec.getNextFrame();
    _decoded['${i + 1}'] = frame.image;
  }
}

class _FakeDelivery implements DeliveryRepository {
  @override
  Future<Delivery?> fetchDelivery(String requestId) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// طلب زي OM-001170: التصنيع بدأ النهاردة، والمدة ٣٠ يوم.
Map<String, dynamic> _data() => <String, dynamic>{
  'order_number': 'OM-001170',
  'lead_days': 30,
  'elapsed_days': 0,
  'delivery_date': '2027-01-21',
  'engineer_name': 'م. عمر',
  'engineer_hours': 6,
  'records': <Map<String, dynamic>>[
    <String, dynamic>{
      'stage_key': 'manufacturing',
      'happened_on': '2026-12-22',
      'expected_on': '2027-01-05',
      'note': 'قص الخشب وتركيب الهيكل جوه الورشة',
      'photos': <Map<String, dynamic>>[
        <String, dynamic>{'id': 'a', 'path': 'uid/r1/a.jpg', 'position': 1},
      ],
    },
  ],
};

Widget _host({
  Size size = const Size(390, 844),
  Map<String, dynamic>? data,
  GoRouter? router,
}) {
  final payload = data ?? _data();
  return ProviderScope(
    overrides: [
      journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(payload)),
      requestRepositoryProvider.overrideWith(
        (ref) => _FakeRequests('in_production'),
      ),
      deliveryRepositoryProvider.overrideWith((ref) => _FakeDelivery()),
      realtimeClientProvider.overrideWithValue(null),
      stagePhotoUrlsProvider.overrideWith(
        (ref, args) async => <String>['https://example.com/a.jpg'],
      ),
      stageImageBuilderProvider.overrideWithValue(
        (url) => SizedBox.expand(
          child: RawImage(image: _decoded['1'], fit: BoxFit.cover),
        ),
      ),
    ],
    child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
      routerConfig:
          router ??
          GoRouter(
            initialLocation: '/order/r1/production',
            routes: [
              GoRoute(
                path: '/order/:id/production',
                builder: (_, state) => OrderProductionScreen(
                  requestId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
      theme: buildAppTheme(
        Sizes(width: size.width, height: size.height, scale: 1, textScale: 1),
      ),
      debugShowCheckedModeBanner: false,
      // الشاشة عربية RTL: الريندر لازم يمشي في نفس اتجاه التطبيق.
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await loadAppFonts();
    await _decodeFixtures();
    HttpOverrides.global = _TestImages();
  });

  testWidgets('المدة بلغة العميل: يوم ١ من ٣٠ وفاضل ٢٩ يوم', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // الدايرة: رقم اليوم في النص و«من ٣٠» تحته.
    expect(find.text('١'), findsWidgets);
    expect(find.text('من ٣٠'), findsOneWidget);
    // «فاضل» ليبيل و«٢٩ يوم» قيمته جنب الدايرة على اليمين.
    expect(find.text('فاضل'), findsOneWidget);
    expect(find.text('٢٩ يوم'), findsOneWidget);
    // عدّاد الأيام: دايرة كبيرة وفي نصها رقم اليوم و«من ٣٠».
    expect(find.byKey(const ValueKey('duration_bar')), findsOneWidget);
    expect(find.text('من ٣٠'), findsOneWidget);
  });

  testWidgets('المرحلة الحالية واضحة ومهندسها جوه كارتـها', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    // المرحلة الحالية: عنوانها ظاهر في بلوكها وفي القايمة.
    expect(find.text('التصنيع'), findsWidgets);
    // المرحلة الحالية بتتعرّف في مكان واحد (الكارت)، والقايمة بتعدّد المراحل.
    expect(find.text('التصنيع'), findsWidgets);
    expect(find.text('التشطيب'), findsOneWidget);
    expect(find.textContaining('المتوقع'), findsWidgets);
    expect(find.textContaining('قص الخشب'), findsWidgets);
    // المهندس وساعاته سطر باهت جوه كارت المرحلة الحالية، مش صف لوحده.
    expect(find.textContaining('مهندس التنفيذ'), findsOneWidget);
    // مفيش صف شيبس ولا سطر «بعدها» — الخط الزمني هو مصدر المراحل وتواريخها.
    expect(find.textContaining('بعدها'), findsNothing);
    expect(find.text('رقم الطلب'), findsNothing);
    // التسليم المتوقع بقى في كارد زجاجي جنب الدايرة.
    expect(find.text('التسليم المتوقع'), findsOneWidget);
  });

  testWidgets('الضغط على المرحلة بيفتح صفحتها', (tester) async {
    final router = GoRouter(
      initialLocation: '/order/r1/production',
      routes: [
        GoRoute(
          path: '/order/:id/production',
          builder: (_, state) =>
              OrderProductionScreen(requestId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/order/:id/stage/:key',
          builder: (_, state) =>
              Scaffold(body: Text('STAGE ${state.pathParameters['key']}')),
        ),
      ],
    );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(router: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('التصنيع').last);
    await tester.pumpAndSettle();
    expect(find.text('STAGE manufacturing'), findsOneWidget);
  });

  testWidgets('صورة مرجعية ٣٩٠', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/production_390.png'),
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
      matchesGoldenFile('../goldens/production_tablet.png'),
    );
  });
}

/// صور وهمية للجاليري: بيكسل واحد ملوّن، عشان الـImage.network يرسم حاجة
/// في التست بدل ما يفشل.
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
