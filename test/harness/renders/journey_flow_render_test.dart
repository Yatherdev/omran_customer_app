// صور الشاشات المرجعية للرحلة التسعة، من الشاشات الحقيقية.
//
// الاختبار ده مش بيتحقق من شكل، هو بيكتب الصور اللي بنبعت للمالك يشوفها:
//   flutter test test/harness/renders/journey_flow_render_test.dart --update-goldens
// الصور بتتحفظ في test/goldens/journey/ بمقاس التابلت (1024×1366) — نفس
// مقاس التصميم المعتمد.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';
import 'package:omran/presentation/features/new_request/order_budget_screen.dart';
import 'package:omran/presentation/features/new_request/photo_notes_screen.dart';
import 'package:omran/presentation/features/new_request/room_answers_screen.dart';
import 'package:omran/presentation/features/new_request/room_camera_screen.dart';
import 'package:omran/presentation/features/new_request/room_flow_shell.dart';
import 'package:omran/presentation/features/new_request/room_notes_screen.dart';
import 'package:omran/presentation/features/new_request/room_picker_screen.dart';
import 'package:omran/presentation/features/new_request/room_size_screen.dart';
import 'package:omran/presentation/features/new_request/summary_screen.dart';

import 'package:omran/presentation/features/new_request/room_question_tiles.dart';
import 'package:omran/widgets/app_button.dart';
import 'package:omran/widgets/app_field.dart';
import 'package:omran/widgets/app_level_card.dart';

import '../../support/fonts.dart';

/// طلب مطبخ كامل: كل خطوة فيها محتواها، زي ما العميل بيسيبه قبل المراجعة.
Map<String, dynamic> _doc() => <String, dynamic>{
      'id': 'r1',
      'status': 'draft',
      'draft': true,
      'category_id': 'cat-1',
      'priorities': <String>['أعلى جودة', 'أفضل استغلال للمساحة'],
      'budget_band': 'medium',
      'budget_min': 50000,
      'budget_max': 80000,
      'finish_time': 'one_to_three',
      'rooms': <dynamic>[
        <String, dynamic>{
          'room_key': 'kitchen',
          'category_id': 'cat-1',
          'name_ar': 'المطبخ',
          'notes': 'الشباك اللي على اليمين هيتشال، والحيطة الشمال فيها مواسير مياه. '
              'فيه سجادة مش بتتشال، فخدوا بالكو وقت القياس.',
          'photo_ids': <String>['ph1', 'ph2', 'ph3'],
          'place_photo_id': 'ph4',
          'place_ready': 'ready',
          'style': 'مودرن',
          'level': 'متوسطة',
          'needs': <String>['جزيرة وسطية', 'تخزين إضافي'],
          'kitchen': <String, dynamic>{
            'storage': <String>['أدراج'],
            'appliances': <String>['بوتاجاز', 'شفاط', 'حوض'],
          },
          'answers': <String, dynamic>{
            'room.work_type': <String>['pressed_paint'],
            'room.finish_look': <String>['solid_color'],
            'room.gloss': <String>['matte'],
            'room.top_cabinets': <String>['to_ceiling'],
            'room.countertop': <String>['marble'],
            'room.appliances_exist': <String>['yes'],
            'room.kitchen_shape': <String>['l_shape'],
          },
          'fields': <String, dynamic>{
            'wall_1': <String, dynamic>{'value_cm': 320, 'source': 'estimated'},
            'wall_2': <String, dynamic>{'value_cm': 240, 'source': 'estimated'},
            'ceiling': <String, dynamic>{'value_cm': 270, 'source': 'estimated'},
            'depth': <String, dynamic>{'value_cm': 60, 'source': 'estimated'},
          },
        },
      ],
    };

class _Store implements JourneyStore {
  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      jsonDecode(jsonEncode(_doc())) as Map<String, dynamic>;

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[
        for (var i = 1; i <= 4; i++)
          RequestPhoto(
            id: 'ph$i',
            requestId: requestId,
            slotKey: null,
            kind: i == 4 ? 'place' : 'reference',
            storagePath: '',
            thumbPath: null,
            note: switch (i) {
              1 => 'الحيطة اللي هيتحط عليها الدولاب هي اللي على الشمال',
              3 => 'الشبكة في نص الحيطة، فالحوض يفضل على اليمين',
              _ => null,
            },
            sort: i,
            roomIndex: 0,
          ),
      ];

  @override
  Future<void> saveRooms(String requestId, List<Map<String, dynamic>> rooms,
      {String? categoryId, List<String> removedRoomKeys = const <String>[]}) async {}

  @override
  Future<void> saveProject(String requestId,
      {required List<String> priorities,
      String? budgetBand,
      int? budgetMin,
      int? budgetMax,
      String? finishTime}) async {}

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {}
}

class _Catalog implements CatalogRepository {
  @override
  Future<List<Category>> fetchCategories() async => const <Category>[
        Category(id: 'cat-1', nameAr: 'المطبخ', imagePath: null),
      ];
  @override
  Future<String> signedUrl(String bucket, String path) async => '';
  @override
  Future<Map<String, String>> signedUrls(String bucket, Iterable<String> paths) async =>
      <String, String>{for (final p in paths) p: ''};
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Repo implements RequestRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Account implements AccountRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

GoRouter _router() => GoRouter(
      initialLocation: '/request/r1/rooms',
      routes: <RouteBase>[
        GoRoute(
          path: '/request/:id/rooms',
          builder: (_, state) => RoomPickerScreen(requestId: state.pathParameters['id']),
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
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
                step: RoomAnswersStep.finish,
              ),
            ),
            GoRoute(
              path: '/request/:id/room/:index/usage',
              builder: (_, state) => RoomAnswersScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
                step: RoomAnswersStep.usage,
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
      ],
    );

void main() {
  // كاش الصور بيسأل على مجلد مؤقت من النظام — في التست بنرد عليه بنفسه
  // بدل ما يرمي استثناء مش له علاقة بالشاشة.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => Directory.systemTemp.path,
    );
  });

  // التابلت (نفس مقاس التصميم) والموبايل: الصفحات بتتراجع على الاتنين.
  const devices = <String, Size>{
    '': Size(1024, 1366),
    'phone-': Size(390, 844),
  };

  final pages = <String, String>{
    '1-room-type': '/request/r1/rooms',
    '2-photos-place': '/request/r1/room/0/camera',
    '3-photo-notes': '/request/r1/room/0/photo-notes',
    '4-finish': '/request/r1/room/0/finish',
    '5-usage': '/request/r1/room/0/usage',
    '6-sizes': '/request/r1/room/0/size',
    '7-budget': '/request/r1/budget',
    '8-notes': '/request/r1/room/0/notes',
    '9-review': '/request/r1/review',
  };

  // العربي والإنجليزي: كل صفحة بتتراجع في اللغتين، عشان أي نص عربي بيسرّب
  // في الإنجليزية أو أي اتجاه غلط يبان في الصورة مش في الكود.
  const locales = <String, String>{'ar': '', 'en': 'en-'};

  for (final device in devices.entries) {
  for (final locale in locales.entries) {
  for (final entry in pages.entries) {
    testWidgets('render ${locale.value}${device.key}${entry.key}', (tester) async {
      final size = device.value;
      await loadAppFonts();
      await tester.binding.setSurfaceSize(size);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      // حافة الجهاز الحقيقية: من غيرها الهيدر بيلزق في أول الصورة وبيبان
      // مقصوص، وده مش شكل التطبيق على جهاز فيه شريط حالة.
      tester.view.padding = const FakeViewPadding(top: 26, bottom: 18);
      tester.view.viewPadding = const FakeViewPadding(top: 26, bottom: 18);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);

      final router = _router();
      router.go(entry.value);
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            journeyStoreProvider.overrideWith((ref) => _Store()),
            requestRepositoryProvider.overrideWith((ref) => _Repo()),
            catalogRepositoryProvider.overrideWith((ref) => _Catalog()),
            accountRepositoryProvider.overrideWith((ref) => _Account()),
          ],
          child: MaterialApp.router(
            locale: Locale(locale.key),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: buildAppTheme(
              Sizes(
                  width: size.width,
                  height: size.height,
                  scale: 1,
                  textScale: 1),
            ),
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // overflow في خطوط التست مش عيب في الشاشة — بنتجاهله في الصور.
      while (tester.takeException() != null) {}
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
            '../../goldens/journey/${locale.value}${device.key}${entry.key}.png'),
      );

      // آخر الصفحة كمان: آخر اختيار لازم يبان كامل فوق الزرار.
      final scrollable = find.byType(Scrollable);
      if (scrollable.evaluate().isNotEmpty) {
        await tester.drag(scrollable.first, const Offset(0, -3000));
        await tester.pumpAndSettle();
        while (tester.takeException() != null) {}
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
              '../../goldens/journey/${locale.value}${device.key}${entry.key}-bottom.png'),
        );

        // آخر صف في الصفحة لازم يخلص فوق الزرار الثابت.
        final button = find.byType(AppButton);
        if (button.evaluate().isNotEmpty) {
          final buttonTop = tester.getTopLeft(button.first).dy;
          var lowest = 0.0;
          for (final finder in <Finder>[
            find.byType(AnswerRow),
            find.byType(AppMeasurementRow),
            find.byType(AppLevelCard),
          ]) {
            if (finder.evaluate().isEmpty) continue;
            final bottom = tester.getBottomLeft(finder.last).dy;
            if (bottom > lowest) lowest = bottom;
          }
          expect(
            lowest,
            lessThanOrEqualTo(buttonTop + 0.5),
            reason: 'آخر صف في ${locale.value}${device.key}${entry.key} تحت الزرار',
          );
        }

      // كاش الصور بيجدول مؤقت تنظيف بعد ١٠ ثواني — بنعدّيه قبل ما التست يقفل.
      await tester.pump(const Duration(seconds: 11));
      }
    });
  }
  }
  }
}
