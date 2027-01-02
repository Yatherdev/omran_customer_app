// خطوة اختيار الأوض: أوضة واحدة بس — اختيار تاني يستبدل الأول، مش يضيف.
//
// شغّله بـ: flutter test test/request/room_picker_single_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/widgets/app_sections.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';
import 'package:omran/presentation/features/new_request/room_picker_screen.dart';

/// كتالوج وهمي: نفس أقسام الكِت بأسماء الداتابيز.
class _FakeCatalog implements CatalogRepository {
  @override
  Future<List<Category>> fetchCategories() async => <Category>[
        for (final s in omranSections)
          Category(id: 'cat-${s.id}', nameAr: s.title, imagePath: null),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// مخزن وهمي: بنسجّل أي حفظ يحصل، والمفروض مفيش حفظ قبل وجود مسودة.
class _FakeStore implements JourneyStore {
  final List<List<Map<String, dynamic>>> roomSaves =
      <List<Map<String, dynamic>>>[];

  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async => null;

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[];

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
    roomSaves.add(rooms);
  }

  @override
  Future<void> saveProject(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
  }) async {}

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {}
}

Widget _host() {
  const size = Size(390, 844);
  return ProviderScope(
    overrides: <Override>[
      catalogRepositoryProvider.overrideWithValue(_FakeCatalog()),
      journeyStoreProvider.overrideWithValue(_FakeStore()),
    ],
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(
        const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
      ),
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: const MediaQueryData(size: size),
        child: const Directionality(
          textDirection: TextDirection.rtl,
          child: RoomPickerScreen(requestId: 'new'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('اختيار أوضة تانية بيستبدل الأولى مش يضيف', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RoomPickerScreen)),
    );

    await tester.tap(find.text('سفرة'));
    await tester.pumpAndSettle();
    var rooms = container.read(journeyControllerProvider('new')).rooms;
    expect(rooms.map((r) => r.nameAr), <String>['سفرة']);

    await tester.tap(find.text('المطبخ'));
    await tester.pumpAndSettle();
    rooms = container.read(journeyControllerProvider('new')).rooms;

    // أوضة واحدة بس، وهي الأخيرة اللي اختارها.
    expect(rooms.map((r) => r.nameAr), <String>['المطبخ']);
    // والصف المختار بيتلوّن، مش بيتحط عليه رقم.
    expect(find.text('١'), findsNothing);
  });

  testWidgets('الضغط على الأوضة المختارة بيشيلها', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RoomPickerScreen)),
    );

    await tester.tap(find.text('دريسنج'));
    await tester.pumpAndSettle();
    expect(
      container.read(journeyControllerProvider('new')).rooms.length,
      1,
    );

    await tester.tap(find.text('دريسنج'));
    await tester.pumpAndSettle();
    expect(container.read(journeyControllerProvider('new')).rooms, isEmpty);
    expect(find.text('١'), findsNothing);
  });
}
