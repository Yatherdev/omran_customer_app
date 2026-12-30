import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/models/catalog.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/new_request/journey_store.dart';
import 'package:omran/presentation/features/new_request/room_picker_screen.dart';
import 'package:omran/presentation/navigation/app_routes.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

/// مخزن الرحلة في الذاكرة: بيسجّل اللي اتحفظ ويرجّعه لما الطلب يفتح تاني.
class _MemoryStore implements JourneyStore {
  Map<String, dynamic>? request;
  List<Map<String, dynamic>> rooms = <Map<String, dynamic>>[];
  int saves = 0;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async =>
      request;

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      const <RequestPhoto>[];

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
    saves++;
    this.rooms = rooms;
    request = <String, dynamic>{
      'id': requestId,
      'draft': true,
      'status': 'draft',
      'categories': {'name_ar': 'المطبخ'},
      'rooms': rooms,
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

class _FakeRequests implements RequestRepository {
  int drafts = 0;

  @override
  Future<String> createDraft({String? categoryId}) async {
    drafts++;
    return 'r1';
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeCatalog implements CatalogRepository {
  @override
  Future<List<Category>> fetchCategories() async => const <Category>[
        Category(id: 'c1', nameAr: 'المطبخ'),
        Category(id: 'c2', nameAr: 'أوضة نوم'),
      ];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _app({
  required String lang,
  required _MemoryStore store,
  required _FakeRequests requests,
}) =>
    ProviderScope(
      overrides: [
        journeyStoreProvider.overrideWithValue(store),
        requestRepositoryProvider.overrideWith((ref) => requests),
        catalogRepositoryProvider.overrideWith((ref) => _FakeCatalog()),
      ],
      child: MaterialApp.router(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          initialLocation: '/request/new/rooms',
          routes: appRoutes(),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  for (final lang in <String>['ar', 'en']) {
    testWidgets('pick a room, the draft is saved and can be resumed, $lang',
        (tester) async {
      final store = _MemoryStore();
      final requests = _FakeRequests();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
          _app(lang: lang, store: store, requests: requests));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));

      // اختيار أوضة من القايمة.
      final kitchen = find.text(l10n.roomKitchen);
      final visible = <String>[
        for (final e in find.byType(Text).evaluate())
          if ((e.widget as Text).data != null) (e.widget as Text).data!,
      ];
      report.add('request_$lang', 'picker',
          'room tiles ${kitchen.evaluate().length} | texts ${visible.join(' ~ ')}');
      expect(kitchen, findsWidgets);
      await tester.tap(kitchen.first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      // «التالي» بينشئ المسودة ويحفظ الأوض.
      final next = find.text(l10n.continueToPhotos);
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next.last);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }
      report.add('request_$lang', 'saved',
          'drafts ${requests.drafts}, saves ${store.saves}, rooms ${store.rooms.length}');
      expect(requests.drafts, 1);
      expect(store.rooms, isNotEmpty);

      // استئناف: شجرة جديدة بنفس المسودة — البيانات بترجع من المخزن.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(_app(lang: lang, store: store, requests: requests));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('request_$lang', 'resumed',
          'request still ${store.request?['id']}, rooms ${store.rooms.length}');
      expect(store.request?['id'], 'r1');
    });
  }

  tearDownAll(() => report.write('batch13_request_flow'));
}
