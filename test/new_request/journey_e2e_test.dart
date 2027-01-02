// الرحلة كاملة من أول شاشة لآخر شاشة، على الشاشات الحقيقية.
//
// اختيار الأوضة ← الصور ← ملاحظات الصور ← المكان ← الأسئلة ← المقاسات
// ← الملاحظات ← الأولويات والميزانية ← المراجعة.
// بعد كل خطوة: مفيش رسالة خطأ، والمراجعة فيها القسم والعدّاد الصح.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/widgets/app_sections.dart';
import 'package:omran/core/nav_guard.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';
import 'package:omran/presentation/features/new_request/order_budget_screen.dart';
import 'package:omran/presentation/features/new_request/photo_notes_screen.dart';
import 'package:omran/presentation/features/new_request/room_camera_screen.dart';
import 'package:omran/presentation/features/new_request/room_flow_shell.dart';
import 'package:omran/presentation/features/new_request/room_notes_screen.dart';
import 'package:omran/presentation/features/new_request/room_picker_screen.dart';
import 'package:omran/presentation/features/new_request/room_answers_screen.dart';
import 'package:omran/presentation/features/new_request/room_size_screen.dart';
import 'package:omran/presentation/features/new_request/summary_screen.dart';
import 'package:omran/widgets/app_button.dart';

/// داتابيز في الذاكرة: نفس اللي بيحصل على السيرفر — اللي بيتحفظ بيتقرا تاني.
class _Db {
  Map<String, dynamic> doc = <String, dynamic>{
    'id': 'r1',
    'status': 'draft',
    'draft': true,
    'rooms': <dynamic>[],
    'categories': <String, dynamic>{'name_ar': 'المطبخ'},
  };
  final List<Map<String, dynamic>> photos = <Map<String, dynamic>>[];
  int submits = 0;

  Map<String, dynamic> copy(Object? v) =>
      jsonDecode(jsonEncode(v)) as Map<String, dynamic>;

  List<Map<String, dynamic>> get rooms =>
      ((doc['rooms'] as List?) ?? const []).cast<Map<String, dynamic>>();
}

class _FakeRepo implements RequestRepository {
  _FakeRepo(this.db);
  final _Db db;

  @override
  Future<String> createDraft({String? categoryId}) async {
    db.doc = <String, dynamic>{
      ...db.doc,
      if (categoryId != null) 'category_id': categoryId,
    };
    return 'r1';
  }

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      db.copy(db.doc);

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[for (final row in db.photos) RequestPhoto.fromJson(row)];

  @override
  Future<Map<String, dynamic>> submit(String requestId) async {
    db.submits++;
    db.doc = <String, dynamic>{
      ...db.doc,
      'status': 'submitted',
      'draft': false,
    };
    return db.doc;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStore implements JourneyStore {
  _FakeStore(this.db);
  final _Db db;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      db.copy(db.doc);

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
      if (categoryId != null) 'category_id': categoryId,
    };
  }

  @override
  Future<void> saveProject(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
  }) async {
    db.doc = <String, dynamic>{
      ...db.doc,
      'priorities': priorities,
      'budget_band': budgetBand,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
    };
  }

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {
    for (final row in db.photos) {
      if (row['id'] == photoId) row['note'] = note;
    }
  }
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
  initialLocation: '/request/new/rooms',
  routes: <RouteBase>[
    GoRoute(
      path: '/request/new/rooms',
      builder: (_, __) => const RoomPickerScreen(),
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
          path: '/request/:id/room/:index/finish',
          builder: (_, state) => RoomAnswersScreen(
            step: RoomAnswersStep.finish,
            requestId: state.pathParameters['id']!,
            index: int.parse(state.pathParameters['index']!),
          ),
        ),
        GoRoute(
          path: '/request/:id/room/:index/usage',
          builder: (_, state) => RoomAnswersScreen(
            step: RoomAnswersStep.usage,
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
      ],
    ),
    GoRoute(
          path: '/request/:id/room/:index/notes',
          builder: (_, state) => RoomNotesScreen(
            requestId: state.pathParameters['id']!,
            index: int.parse(state.pathParameters['index']!),
          ),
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
    GoRoute(
      path: '/request/:id/sent',
      builder: (_, __) => const Scaffold(body: Text('sent-screen')),
    ),
  ],
);

/// تطبيق الرحلة كامل على الشاشات الحقيقية، بمخزن في الذاكرة.
Future<GoRouter> _pumpJourney(
  WidgetTester tester,
  _Db db, {
  Locale locale = const Locale('ar'),
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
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
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildAppTheme(
          const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
        ),
        routerConfig: router,
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('الرحلة كاملة: من اختيار الأوضة للمراجعة من غير خطأ واحد', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    // خطوط التست مربعة (Ahem) فالنص العربي بيطلع أعرض من الحقيقة وبيعمل
    // overflow مش موجود على الجهاز. بنتجاهل overflow بس — أي استثناء تاني
    // بيفشّل التست زي العادي.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);
    resetPushGuard();
    final db = _Db();
    // صورة واحدة موجودة على الطلب (بدل الكاميرا في التست).
    db.photos.add(<String, dynamic>{
      'id': 'ph1',
      'request_id': 'r1',
      'slot_key': null,
      'kind': 'reference',
      'storage_path': 'r1/ph1.jpg',
      'sort': 0,
      'room_index': 0,
    });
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
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
          ),
          routerConfig: router,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // خطوط التست مربعة (Ahem) فالنص العربي بيطلع أعرض من الحقيقة وبيعمل
    // overflow مش موجود على الجهاز — بنتجاهل overflow بس، وأي استثناء تاني
    // بيفشّل التست.
    void drain(String where) {
      Object? e;
      while ((e = tester.takeException()) != null) {
        final text = e.toString();
        if (text.contains('overflowed')) continue;
        fail('استثناء في $where: $text');
      }
    }

    Future<void> tapPrimary(String where) async {
      // الزرار الأساسي بقى جوه الفيو نفسه في شاشة المقاسات، فبندوّر على
      // AppButton الأول وبعدين على FilledButton.
      final appButton = find.byType(AppButton);
      final target = appButton.evaluate().isNotEmpty
          ? appButton.first
          : find.byType(FilledButton).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      drain(where);
      // مفيش بانر خطأ بعد أي خطوة.
      expect(
        find.textContaining('مش قادرين'),
        findsNothing,
        reason: 'رسالة خطأ في $where',
      );
    }

    // ١ · اختيار الأوضة.
    await tester.tap(find.text('المطبخ'));
    await tester.pumpAndSettle();
    drain('اختيار النوع');
    await tapPrimary('اختيار النوع');

    expect(find.byType(RoomCameraScreen), findsOneWidget);
    expect(db.rooms, hasLength(1));
    expect(db.rooms.first['category_id'], isNotEmpty);

    // ٢ · الصور والمكان: صور الأوضة وجاهزية المكان في نفس الصفحة.
    await tester.ensureVisible(find.text('المكان جاهز للقياس (متشطب)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المكان جاهز للقياس (متشطب)'));
    await tester.pumpAndSettle();
    drain('الصور والمكان');
    await tapPrimary('الصور والمكان');
    expect(find.byType(PhotoNotesScreen), findsOneWidget);

    // ٣ · ملاحظات الصور.
    await tester.enterText(find.byType(TextField).first, 'الحيطة الشمال');
    await tester.pumpAndSettle();
    drain('ملاحظات الصور');
    await tapPrimary('ملاحظات الصور');
    expect(find.byType(RoomAnswersScreen), findsOneWidget);

    // ٤ · الطراز والخامات.
    await tester.ensureVisible(find.text('مودرن'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مودرن'));
    await tester.pumpAndSettle();
    drain('الطراز والخامات');
    await tapPrimary('الطراز والخامات');

    // ٥ · الاستخدام والأجهزة.
    expect(find.byType(RoomAnswersScreen), findsOneWidget);
    await tester.ensureVisible(find.text('جزيرة وسطية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('جزيرة وسطية'));
    await tester.pumpAndSettle();
    drain('الاستخدام والأجهزة');
    await tapPrimary('الاستخدام والأجهزة');
    expect(find.byType(RoomSizeScreen), findsOneWidget);

    // ٦ · المقاسات.
    await tapPrimary('المقاسات');
    expect(find.byType(OrderBudgetScreen), findsOneWidget);

    // ٧ · الأولويات والميزانية.
    await tester.tap(find.text('أعلى جودة'));
    await tester.pumpAndSettle();
    await tapPrimary('الأولويات والميزانية');
    expect(find.byType(RoomNotesScreen), findsOneWidget);

    // ٨ · ملاحظات الأوضة وميعاد الشغل.
    await tester.enterText(find.byType(TextField).first, 'باب على الشمال');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('من شهر لـ٣ شهور'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('من شهر لـ٣ شهور'));
    await tester.pumpAndSettle();
    drain('الملاحظات');
    await tapPrimary('الملاحظات');
    expect(find.byType(SummaryScreen), findsOneWidget);

    // ٩ · المراجعة: القسم والعدّاد والأوضة والمقاسات.
    expect(find.text('المطبخ'), findsWidgets);
    expect(find.text('طلبك'), findsNothing);
    expect(find.textContaining('جاهزة'), findsWidgets);
    expect(find.textContaining('من ٠'), findsNothing);
    expect(db.doc['rooms'], hasLength(1));
    expect(db.rooms.first['notes'], 'باب على الشمال');
    expect((db.rooms.first['fields'] as Map), isNotEmpty);
    expect(db.doc['category_id'], isNotEmpty);
  });

  testWidgets('دوسة مكررة على «كمّل» مبتوقعش التطبيق ومبتفتحش شاشتين', (
    tester,
  ) async {
    resetPushGuard();
    final db = _Db();
    db.photos.add(<String, dynamic>{
      'id': 'ph1',
      'request_id': 'r1',
      'slot_key': null,
      'kind': 'reference',
      'storage_path': 'r1/ph1.jpg',
      'sort': 0,
      'room_index': 0,
    });
    await _pumpJourney(tester, db);

    await tester.tap(find.text('المطبخ'));
    await tester.pumpAndSettle();
    // خطوة الأوض بقت فيو بزرار جوه نفسه، مش AppButton.
    final roomsNext = find.byType(AppButton).evaluate().isNotEmpty
        ? find.byType(AppButton).first
        : find.byType(FilledButton).first;
    await tester.tap(roomsNext);
    await tester.pumpAndSettle();
    expect(find.byType(RoomCameraScreen), findsOneWidget);

    // دوسة مكررة على «كمّل» قبل ما الشاشة تتنقل.
    final button = find.byType(AppButton).first;
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();

    // شاشة واحدة بس، ومفيش استثناء (تكرار الـpush كان بيرمي
    // !_keyReservation.contains(key) ويقع التطبيق).
    expect(tester.takeException(), isNull);
    expect(find.byType(PhotoNotesScreen), findsOneWidget);
    expect(find.byType(RoomCameraScreen), findsNothing);
  });

  testWidgets('خطوة صورة المكان تعرض الإنجليزية عند اختيارها', (tester) async {
    // اختبار الرحلة يستخدم خط Ahem الافتراضي، الذي يسبب overflow مع العربية.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);
    resetPushGuard();
    final db = _Db();
    db.photos.add(<String, dynamic>{
      'id': 'ph1',
      'request_id': 'r1',
      'slot_key': null,
      'kind': 'reference',
      'storage_path': 'r1/ph1.jpg',
      'sort': 0,
      'room_index': 0,
    });
    await _pumpJourney(tester, db, locale: const Locale('en'));

    Future<void> tapPrimary() async {
      final appButton = find.byType(AppButton);
      final target = appButton.evaluate().isNotEmpty
          ? appButton.first
          : find.byType(FilledButton).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      Object? error;
      while ((error = tester.takeException()) != null) {
        if (error.toString().contains('overflowed')) continue;
        fail(error.toString());
      }
    }

    await tester.ensureVisible(find.text('Kitchen'));
    await tester.tap(find.text('Kitchen'));
    await tester.pumpAndSettle();
    // ١ · اختيار النوع ← ٢ · الصور والمكان.
    await tapPrimary();
    expect(find.byType(RoomCameraScreen), findsOneWidget);
    expect(find.text('Photos of the kitchen and the place'), findsOneWidget);
    expect(find.text('When will the space be ready?'), findsOneWidget);
    expect(
      find.text('The place is ready to measure (finished)'),
      findsOneWidget,
    );
    expect(find.textContaining('Continue to photo notes'), findsOneWidget);

    await tester.tap(find.text('The place is ready to measure (finished)'));
    await tester.pumpAndSettle();
    await tapPrimary();
    expect(find.byType(PhotoNotesScreen), findsOneWidget);

    // ٣ · ملاحظات الصور ← ٤ · الطراز والخامات.
    await tapPrimary();
    expect(find.byType(RoomAnswersScreen), findsOneWidget);
    expect(find.text('Questions about the kitchen'), findsOneWidget);
    expect(find.text('Work type'), findsOneWidget);
    expect(find.text('Gloss'), findsOneWidget);
    expect(find.text('Continue to use and appliances'), findsOneWidget);

    // ٥ · الاستخدام والأجهزة ← ٦ · المقاسات.
    await tapPrimary();
    expect(find.text('Do you have the appliances yet?'), findsOneWidget);
    await tapPrimary();
    expect(find.byType(RoomSizeScreen), findsOneWidget);
    expect(find.text('Measurement source'), findsOneWidget);
    expect(find.text('Wall lengths'), findsOneWidget);
    expect(
      find.text('Continue to priorities and budget'),
      findsOneWidget,
    );

    // ٧ · الأولويات والميزانية ← ٨ · الملاحظات وميعاد الشغل.
    await tapPrimary();
    await tapPrimary();
    expect(find.byType(RoomNotesScreen), findsOneWidget);
    expect(find.text('When do you need the work?'), findsOneWidget);
    expect(find.text('Continue to review'), findsOneWidget);
  });
}
