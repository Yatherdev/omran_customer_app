// سرعة الرحلة: كل اختيار بيتحدّث في نفس الفريم، ومفيش أي مؤشر تحميل.
//
// السبب اللي التست ده بيحرسه: الشاشة كانت بتعمل لودينج كبير مع كل حفظ
// (busy مربوط بحالة الحفظ) وبتستنى الشبكة قبل الانتقال. الاختيار نفسه
// بيتسجل في الحالة فورًا، والحفظ في الخلفية.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';
import 'package:omran/presentation/features/new_request/room_answers_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

/// مخزن بطيء: الحفظ بيعلّق — أي مؤشر مربوط بالحفظ لازم يبان لو موجود.
class _SlowStore implements JourneyStore {
  final Completer<void> saveGate = Completer<void>();
  int saves = 0;

  Map<String, dynamic> doc = <String, dynamic>{
    'id': 'r1',
    'status': 'draft',
    'rooms': <dynamic>[
      <String, dynamic>{
        'room_key': 'kitchen',
        'category_id': 'cat-1',
        'name_ar': 'المطبخ',
        'needs': <String>[],
        'fields': <String, dynamic>{},
        'photo_ids': <String>[],
      },
    ],
  };

  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      jsonDecode(jsonEncode(doc)) as Map<String, dynamic>;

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
    saves++;
    await saveGate.future;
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

class _Cat implements CatalogRepository {
  @override
  Future<List<Category>> fetchCategories() async =>
      const <Category>[Category(id: 'cat-1', nameAr: 'المطبخ', imagePath: null)];
  @override
  Future<String> signedUrl(String bucket, String path) async =>
      'https://example.test/$bucket/$path';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Acc implements AccountRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Repo implements RequestRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('اختيار في الأسئلة: الواجهة بتتحدّث في نفس الفريم ومفيش لودينج',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = _SlowStore();
    final router = GoRouter(
      initialLocation: '/request/r1/room/0/finish',
      routes: <RouteBase>[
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
          builder: (_, __) => const Scaffold(body: Text('usage-screen')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          journeyStoreProvider.overrideWith((ref) => store),
          requestRepositoryProvider.overrideWith((ref) => _Repo()),
          catalogRepositoryProvider.overrideWith((ref) => _Cat()),
          accountRepositoryProvider.overrideWith((ref) => _Acc()),
        ],
        child: MaterialApp.router(
          locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
          ),
          routerConfig: router,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RoomAnswersScreen)),
    );
    final state = container.read(journeyControllerProvider('r1'));

    // فريم واحد بس بعد الدوسة.
    await tester.tap(find.text('مودرن'));
    await tester.pump();

    // الاختيار في الحالة على طول، والواجهة اترسمت بيه في نفس الفريم.
    expect(
      container.read(journeyControllerProvider('r1')).room(0).style,
      'مودرن',
    );
    expect(state.room(0).style, isNot('اقتصادي'));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('بيتحفظ'), findsNothing);
    expect(find.text('مودرن'), findsOneWidget);

    // وبعد ما الـdebounce يخلص والحفظ يعلّق في الشبكة: مفيش لودينج برضه،
    // والزرار شغّال.
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(store.saves, 1, reason: 'الحفظ بيحصل في الخلفية');
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('بيتحفظ'), findsNothing);

    // الانتقال فوري حتى والحفظ لسه معلّق.
    await tester.tap(find.textContaining('كمّل للاستخدام والأجهزة'));
    await tester.pumpAndSettle();
    expect(find.text('usage-screen'), findsOneWidget);

    store.saveGate.complete();
    await tester.pumpAndSettle();
  });
}
