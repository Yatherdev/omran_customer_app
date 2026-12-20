// العدد الكلي لخطوات الرحلة: قيمة واحدة لكل طلب، من أول شاشة لآخرها.
//
// كان الشريط يقول «الخطوة الأولى من تلاتة» في شاشة الصور و«الخطوة الرابعة
// من تسعة» في شاشة المكان في نفس الطلب، لأن العدد كان بيتحسب في كل شاشة من
// مصدر مختلف (خطة محفوظة، وذاكرة آخر محاولة). التست ده بيمشي على كل شاشة في
// المسارات التلاتة ويتأكد إن سطر الهيدر والشريط بيقولوا نفس الرقم.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/kit/app_sections.dart';
import 'package:omran/core/nav_guard.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/presentation/features/request/journey_controller.dart';
import 'package:omran/presentation/features/request/journey_steps.dart';
import 'package:omran/presentation/features/request/order_budget_screen.dart';
import 'package:omran/presentation/features/request/photo_notes_screen.dart';
import 'package:omran/presentation/features/request/room_camera_screen.dart';
import 'package:omran/presentation/features/request/room_flow_shell.dart';
import 'package:omran/presentation/features/request/room_notes_screen.dart';
import 'package:omran/presentation/features/request/room_picker_screen.dart';
import 'package:omran/presentation/features/request/room_place_screen.dart';
import 'package:omran/presentation/features/request/room_questions_screen.dart';
import 'package:omran/presentation/features/request/room_size_screen.dart';
import 'package:omran/presentation/features/request/summary_screen.dart';
import 'package:omran/widgets/app_step_bar.dart';

/// داتابيز في الذاكرة: نفس اللي بيحصل على السيرفر.
class _Db {
  _Db(List<Map<String, dynamic>> rooms)
      : doc = <String, dynamic>{
          'id': 'r1',
          'status': 'draft',
          'draft': true,
          'rooms': rooms,
          'categories': <String, dynamic>{'name_ar': 'المطبخ'},
        };

  Map<String, dynamic> doc;
  final List<Map<String, dynamic>> photos = <Map<String, dynamic>>[];

  Map<String, dynamic> copy(Object? v) =>
      jsonDecode(jsonEncode(v)) as Map<String, dynamic>;
}

class _FakeRepo implements RequestRepository {
  _FakeRepo(this.db);
  final _Db db;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async => db.copy(db.doc);

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[for (final row in db.photos) RequestPhoto.fromJson(row)];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStore implements JourneyStore {
  _FakeStore(this.db);
  final _Db db;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async => db.copy(db.doc);

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[for (final row in db.photos) RequestPhoto.fromJson(row)];

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
    db.doc = <String, dynamic>{
      ...db.doc,
      'rooms': db.copy(<String, dynamic>{'r': rooms})['r'],
    };
  }

  @override
  Future<void> saveProject(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
  }) async {}

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {}
}

class _FakeCatalog implements CatalogRepository {
  @override
  Future<List<Category>> fetchCategories() async => <Category>[
        for (final s in omranSections)
          Category(id: 'cat-${s.id}', nameAr: s.title, imagePath: null),
      ];

  @override
  Future<String> signedUrl(String bucket, String path) async =>
      'https://example.test/$bucket/$path';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccount implements AccountRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GoRouter _router() => GoRouter(
      initialLocation: '/request/r1/rooms',
      routes: <RouteBase>[
        GoRoute(
          path: '/request/:id/rooms',
          builder: (_, state) =>
              RoomPickerScreen(requestId: state.pathParameters['id']),
        ),
        ShellRoute(
          builder: (context, state, child) =>
              RoomFlowShell(state: state, child: child),
          routes: <RouteBase>[
            GoRoute(
              path: '/request/:id/room/:index/camera',
              builder: (_, state) => RoomCameraScreen(
                requestId: state.pathParameters['id'],
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
            GoRoute(
              path: '/request/:id/room/:index/photo-notes',
              builder: (_, state) => PhotoNotesScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
            GoRoute(
              path: '/request/:id/room/:index/place',
              builder: (_, state) => RoomPlaceScreen(
                requestId: state.pathParameters['id'],
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
            GoRoute(
              path: '/request/:id/room/:index/questions',
              builder: (_, state) => RoomQuestionsScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
            GoRoute(
              path: '/request/:id/room/:index/size',
              builder: (_, state) => RoomSizeScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
            GoRoute(
              path: '/request/:id/room/:index/notes',
              builder: (_, state) => RoomNotesScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/request/:id/budget',
          builder: (_, state) =>
              OrderBudgetScreen(requestId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/request/:id/review',
          builder: (_, state) =>
              SummaryScreen(requestId: state.pathParameters['id']!),
        ),
      ],
    );

Map<String, dynamic> _room(String key, String name) => <String, dynamic>{
      'room_key': key,
      'category_id': 'cat-$key',
      'name_ar': name,
      'notes': '',
      'fields': <String, dynamic>{},
      'needs': <String>[],
      'photo_ids': <String>[],
    };

/// مسار الشاشة اللي بيعرض الخطوة دي.
String _routeFor(JourneyStop stop) {
  switch (stop.key) {
    case JourneyPlan.roomsKey:
      return '/request/r1/rooms';
    case JourneyPlan.budgetKey:
      return '/request/r1/budget';
    case JourneyPlan.reviewKey:
      return '/request/r1/review';
    default:
      const leaf = <String, String>{
        JourneyPlan.designKey: 'camera',
        JourneyPlan.photoNotesKey: 'photo-notes',
        JourneyPlan.placeKey: 'place',
        JourneyPlan.questionsKey: 'questions',
        JourneyPlan.sizeKey: 'size',
        JourneyPlan.roomNotesKey: 'notes',
      };
      return '/request/r1/room/${stop.roomIndex}/${leaf[stop.key]}';
  }
}

void main() {
  test('عدد خطوات كل مسار محسوب من نوع الطلب', () {
    // أوضة واحدة: اختيار الأوضة + ٦ خطوات الأوضة + الأولويات + المراجعة.
    expect(const JourneyPlan(roomCount: 1).stops, hasLength(9));
    // فرش كامل: نفس السلسلة لكل أوضة مختارة.
    expect(const JourneyPlan(roomCount: 2).stops, hasLength(15));
    expect(const JourneyPlan(roomCount: 3).stops, hasLength(21));
    // «أخرى»: صور + ملاحظاتك + المراجعة.
    expect(const JourneyPlan(roomCount: 1, simple: true).stops, hasLength(3));
  });

  final paths = <String, List<Map<String, dynamic>>>{
    'أوضة واحدة': <Map<String, dynamic>>[_room('kitchen', 'المطبخ')],
    'فرش كامل (٣ أوض)': <Map<String, dynamic>>[
      _room('kitchen', 'المطبخ'),
      _room('bedroom', 'غرفة النوم'),
      _room('dining', 'سفرة'),
    ],
    'أخرى': <Map<String, dynamic>>[_room('other', 'أخرى')],
  };

  for (final entry in paths.entries) {
    testWidgets('مسار «${entry.key}»: نفس العدد على كل شاشة',
        (tester) async {
      resetPushGuard();
      // خطوط التست مربعة (Ahem) فالنص العربي بيطلع أعرض من الحقيقة وبيعمل
      // overflow مش موجود على الجهاز — بنتجاهل overflow بس.
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.exceptionAsString().contains('overflowed')) return;
        originalOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = originalOnError);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final db = _Db(entry.value);
      final router = _router();
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            requestRepositoryProvider.overrideWith((ref) => _FakeRepo(db)),
            journeyStoreProvider.overrideWith((ref) => _FakeStore(db)),
            catalogRepositoryProvider.overrideWith((ref) => _FakeCatalog()),
            accountRepositoryProvider.overrideWith((ref) => _FakeAccount()),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(
              const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
            ),
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // الخطة الواحدة اللي الشاشات كلها بتقراها.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      final plan = container.read(journeyPlanProvider('r1'));
      expect(plan, isNotNull, reason: 'الخطة لازم تكون معروفة بعد القراءة');

      void drain(String where) {
        Object? e;
        while ((e = tester.takeException()) != null) {
          final text = e.toString();
          if (text.contains('overflowed')) continue;
          fail('استثناء في $where: $text');
        }
      }

      for (var i = 0; i < plan!.stops.length; i++) {
        final stop = plan.stops[i];
        final step = i + 1;
        final route = _routeFor(stop);
        final label = '${entry.key} · $route';
        router.go(route);
        await tester.pumpAndSettle();
        drain(label);

        // ١ · سطر الهيدر: «الخطوة الرابعة من تسعة · المكان».
        expect(
          find.text(plan.subtitleAt(step)),
          findsOneWidget,
          reason: 'سطر الخطوة في $label',
        );
        // ٢ · الشريط المرسوم: نفس العدد ونفس رقم الخطوة.
        final bar = tester.widget<AppProgressSteps>(
          find.byType(AppProgressSteps),
        );
        expect(bar.steps.total, plan.bar.total,
            reason: 'عدد قطع الشريط في $label');
        expect(bar.current, step, reason: 'رقم الخطوة في $label');

        // الجدول اللي بيتبعت في التقرير.
        // ignore: avoid_print
        print('ROW|${entry.key}|${stop.label}|$step|${plan.subtitleAt(step)}'
            '|${bar.steps.total}');
      }
    });
  }
}
