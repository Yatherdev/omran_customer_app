// زر «إرسال الطلب إلى عمران» في شاشة المراجعة.
//
// الشرط اللي بيتحرس هنا: أي تعديل لسه في الـdebounce بيتحفظ قبل الإرسال،
// ولو الحفظ فشل الطلب **مبيتبعتش** والشاشة بتقول للعميل. الغلطة دي كانت
// بترجع من غير ما أي تست يمسكها، لأن التستات كانت على الـhelper بس.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/presentation/features/request/journey_controller.dart';
import 'package:omran/presentation/features/request/journey_steps.dart';
import 'package:omran/presentation/features/request/summary_screen.dart';

const _requestRow = <String, dynamic>{
  'id': 'r1',
  'order_number': 'OM-001033',
  'status': 'draft',
  'draft': true,
  'work_type': 'single_piece',
  'rooms': <dynamic>[],
  'categories': <String, dynamic>{'name_ar': 'مطبخ'},
};

/// مستودع طلبات: صورة واحدة جاهزة، وعدّاد للإرسال.
class _FakeRequests implements RequestRepository {
  _FakeRequests();

  int submits = 0;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async => _requestRow;

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async => [
    RequestPhoto(
      id: 'p0',
      requestId: requestId,
      slotKey: 'wall',
      kind: 'reference',
      storagePath: 'r1/p0.jpg',
    ),
  ];

  @override
  Future<Map<String, dynamic>> submit(String requestId) async {
    submits++;
    return <String, dynamic>{'id': requestId, 'status': 'submitted'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCatalog implements CatalogRepository {
  @override
  Future<String> signedUrl(String bucket, String path) async =>
      'https://example.test/$bucket/$path';

  @override
  Future<List<Category>> fetchCategories() async =>
      const <Category>[Category(id: 'cat-1', nameAr: 'مطبخ', imagePath: null)];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccount implements AccountRepository {
  @override
  Future<List<CustomerAddress>> fetchAddresses() async =>
      const <CustomerAddress>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// كنترولر الرحلة: الحفظ بيرجّع اللي التست عايزه، وبيعدّ مرات النداء.
class _FakeJourneyController extends JourneyController {
  _FakeJourneyController({required this.saved});

  final bool saved;
  int flushes = 0;

  @override
  JourneyState build(String requestId) => JourneyState(
        requestId: requestId,
        loaded: true,
        // المسودة نفسها: أوضة بقسمها وصورة — المراجعة بتقرا من هنا.
        categoryId: 'cat-1',
        rooms: const <RoomDraft>[
          RoomDraft(roomKey: 'kitchen', categoryId: 'cat-1', nameAr: 'المطبخ'),
        ],
        photos: const <RequestPhoto>[
          RequestPhoto(
            id: 'p0',
            requestId: 'r1',
            slotKey: 'wall',
            kind: 'reference',
            storagePath: 'r1/p0.jpg',
          ),
        ],
      );

  @override
  Future<void> ensureRead() async {}

  @override
  Future<bool> flush() async {
    flushes++;
    return saved;
  }

  @override
  String? get lastError => null;
}

GoRouter _router() => GoRouter(
  initialLocation: '/review',
  routes: [
    GoRoute(
      path: '/review',
      builder: (context, state) => const SummaryScreen(requestId: 'r1'),
    ),
    GoRoute(
      path: '/request/:id/sent',
      builder: (context, state) => const Scaffold(body: Text('sent-screen')),
    ),
  ],
);

Widget _host({
  required _FakeJourneyController controller,
  required _FakeRequests requests,
}) => ProviderScope(
  overrides: [
    requestRepositoryProvider.overrideWith((ref) => requests),
    catalogRepositoryProvider.overrideWith((ref) => _FakeCatalog()),
    accountRepositoryProvider.overrideWith((ref) => _FakeAccount()),
    journeyControllerProvider.overrideWith(() => controller),
    journeyPlanProvider('r1').overrideWith(
      (ref) async => const JourneyPlan(roomCount: 1),
    ),
  ],
  child: MaterialApp.router(
    theme: buildAppTheme(
      const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
    ),
    routerConfig: _router(),
    debugShowCheckedModeBanner: false,
  ),
);

Future<void> _tapSubmit(WidgetTester tester) async {
  final button = find.text('إرسال الطلب إلى عمران');
  expect(button, findsOneWidget);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('الحفظ فشل: الطلب مبيتبعتش والعميل بيشوف السبب', (tester) async {
    final requests = _FakeRequests();
    final controller = _FakeJourneyController(saved: false);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      _host(controller: controller, requests: requests),
    );
    await tester.pumpAndSettle();

    await _tapSubmit(tester);

    expect(controller.flushes, 1);
    expect(requests.submits, 0);
    expect(find.textContaining('مش قادرين نحفظ'), findsOneWidget);
    expect(find.text('sent-screen'), findsNothing);
  });

  testWidgets('الحفظ نجح: الطلب بيتبعت وبيوصل لشاشة التأكيد', (tester) async {
    final requests = _FakeRequests();
    final controller = _FakeJourneyController(saved: true);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      _host(controller: controller, requests: requests),
    );
    await tester.pumpAndSettle();

    await _tapSubmit(tester);

    expect(controller.flushes, 1);
    expect(requests.submits, 1);
    expect(find.text('sent-screen'), findsOneWidget);
  });
}
