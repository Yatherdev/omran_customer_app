// اختبار خطوة الخامات: الشاشة بتقرا الكتالوج، والعميل بيختار لون فيتحفظ،
// والكتالوج الفاضي بيتخطى للمقاسات. كله من غير شبكة: الواجهتين
// (MaterialsStore وJourneyStore) ليهم نسخ وهمية هنا.
//
// شغّله بـ: flutter test test/request/room_materials_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/presentation/features/request/journey_controller.dart';
import 'package:omran/presentation/features/request/room_materials_screen.dart';

const _requestId = 'r1';

/// كتالوج وهمي بيسجّل كل اختيار.
class FakeMaterials implements MaterialsStore {
  FakeMaterials(this.catalog);

  final List<MaterialManufacturer> catalog;
  final List<Map<String, String>> saved = <Map<String, String>>[];
  bool failSave = false;

  @override
  Future<List<MaterialManufacturer>> fetchMaterialCatalog() async => catalog;

  @override
  Future<MaterialChoice?> fetchMaterialChoice(
    String requestId,
    int roomIndex,
  ) async => null;

  @override
  Future<void> saveMaterialChoice(
    String requestId,
    int roomIndex, {
    required String manufacturerId,
    required String colorId,
    required bool sampleRequested,
  }) async {
    if (failSave) throw StateError('offline');
    saved.add(<String, String>{
      'request': requestId,
      'room': '$roomIndex',
      'maker': manufacturerId,
      'color': colorId,
      'sample': '$sampleRequested',
    });
  }
}

/// طلب فيه أوضة واحدة اسمها المطبخ.
class FakeJourney implements JourneyStore {
  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async =>
      <String, dynamic>{
        'id': requestId,
        'journey_mode': 'full',
        'rooms': <Map<String, dynamic>>[
          <String, dynamic>{
            'room_key': 'kitchen',
            'category_id': 'c1',
            'name_ar': 'المطبخ',
            'photo_ids': <String>['p1'],
            'needs': <String>[],
            'fields': <String, dynamic>{},
            'notes': '',
          },
        ],
        'priorities': <String>[],
        'budget_band': 'undecided',
      };

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[];

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {}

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

MaterialManufacturer _maker(String id, String name, List<String> colors) =>
    MaterialManufacturer(
      id: id,
      name: name,
      kind: 'countertop',
      colors: <MaterialColorOption>[
        for (final c in colors)
          MaterialColorOption(
            id: c,
            manufacturerId: id,
            code: c,
            nameAr: 'لون $c',
            hex: 'C8A165',
          ),
      ],
    );

Widget _app(FakeMaterials materials) {
  final router = GoRouter(
    initialLocation: '/request/$_requestId/room/0/materials',
    routes: <RouteBase>[
      GoRoute(
        path: '/request/:id/room/:index/materials',
        // الشاشة بتترسم جوه Scaffold الشِل في التطبيق، والاختبار بيعمل نفس
        // الحاجة عشان الـMaterial اللي أزرار الكروت محتاجاه.
        builder: (_, state) => Scaffold(
          body: RoomMaterialsScreen(
            requestId: state.pathParameters['id']!,
            index: int.parse(state.pathParameters['index']!),
          ),
        ),
      ),
      GoRoute(
        path: '/request/:id/room/:index/size',
        builder: (_, __) => const Scaffold(body: Text('شاشة المقاسات')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      journeyStoreProvider.overrideWithValue(FakeJourney()),
      materialsStoreProvider.overrideWithValue(materials),
    ],
    child: MaterialApp.router(
      theme: buildAppTheme(
        const Sizes(width: 412, height: 844, scale: 1, textScale: 1),
      ),
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets('اختيار لون بيحفظ المصنع واللون', (tester) async {
    final materials = FakeMaterials(<MaterialManufacturer>[
      _maker('m1', 'Good Wood', <String>['c1', 'c2']),
    ]);
    await tester.pumpWidget(_app(materials));
    await tester.pumpAndSettle();

    expect(find.text('خامات المطبخ'), findsOneWidget);
    expect(find.text('Good Wood'), findsOneWidget);

    await tester.ensureVisible(find.text('لون c2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('لون c2'));
    await tester.pumpAndSettle();

    expect(find.text('عايز عينة من الخامة'), findsOneWidget);
    expect(materials.saved.length, 1);
    expect(materials.saved.first['maker'], 'm1');
    expect(materials.saved.first['color'], 'c2');
    expect(materials.saved.first['sample'], 'false');
  });

  testWidgets('كتالوج فاضي بيتخطى للمقاسات بهدوء', (tester) async {
    final materials = FakeMaterials(<MaterialManufacturer>[]);
    await tester.pumpWidget(_app(materials));
    await tester.pumpAndSettle();

    expect(find.text('شاشة المقاسات'), findsOneWidget);
    expect(find.text('خامات المطبخ'), findsNothing);
  });
}
