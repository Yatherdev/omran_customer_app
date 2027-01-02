// الرحلة كاملة على الكنترولر: أوضة ← صور ← ملاحظات ← مكان ← أسئلة ← مقاسات
// ← أولويات ← مراجعة.
//
// بعد كل خطوة بنقرا الطلب من السيرفر تاني (زي ما الشاشة بتعمل)، والأوضة
// واللي اتكتب فيها لازم يفضلوا موجودين — مفيش رجوع خطوة لورا ولا خطأ حفظ.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models.dart';
import 'package:omran/presentation/features/new_request/room_journey.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';

/// مخزن في الذاكرة بيعمل زي السيرفر: اللي بيتحفظ بيتقرا تاني.
class _MemStore implements JourneyStore {
  Map<String, dynamic> doc = <String, dynamic>{
    'id': 'r1',
    'status': 'draft',
    'rooms': <dynamic>[],
  };
  final List<Map<String, dynamic>> photoRows = <Map<String, dynamic>>[];
  int roomSaves = 0;

  Map<String, dynamic> _copy(Map<String, dynamic> m) =>
      jsonDecode(jsonEncode(m)) as Map<String, dynamic>;

  void addPhotoRow(String id, {String kind = 'reference'}) {
    photoRows.add(<String, dynamic>{
      'id': id,
      'request_id': 'r1',
      'slot_key': null,
      'kind': kind,
      'storage_path': 'r1/$id.jpg',
      'sort': photoRows.length,
      'room_index': 0,
    });
  }

  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async =>
      _copy(doc);

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      <RequestPhoto>[for (final row in photoRows) RequestPhoto.fromJson(row)];

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
    roomSaves++;
    doc = <String, dynamic>{...doc, 'rooms': _copy(<String, dynamic>{'r': rooms})['r']};
    if (categoryId != null) doc['category_id'] = categoryId;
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
    doc = <String, dynamic>{
      ...doc,
      'priorities': priorities,
      'budget_band': budgetBand,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
    };
  }

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {
    for (final row in photoRows) {
      if (row['id'] == photoId) row['note'] = note;
    }
  }
}

void main() {
  late ProviderContainer container;
  late _MemStore store;
  late JourneyController ctl;

  JourneyState state() => container.read(journeyControllerProvider('r1'));

  setUp(() {
    store = _MemStore();
    container = ProviderContainer(
      overrides: <Override>[journeyStoreProvider.overrideWithValue(store)],
    );
    ctl = container.read(journeyControllerProvider('r1').notifier);
  });

  tearDown(() => container.dispose());

  Future<void> pickBedroom() async {
    await ctl.load();
    ctl.pickRoom(
      const PickedRoom(
        roomKey: 'bedroom',
        categoryId: 'cat-bedroom',
        nameAr: 'أوضة نوم',
      ),
    );
    expect(await ctl.flush(), isTrue);
  }

  test('الرحلة كاملة: كل خطوة بتتحفظ والقراءة التانية بتلاقيها', () async {
    // ١ · اختيار الأوضة.
    await pickBedroom();
    expect(store.doc['rooms'], hasLength(1));

    // ٢ · الصور، وبعدها قراءة تانية زي شاشة الكاميرا.
    store.addPhotoRow('ph1');
    ctl.addPhotoIds(0, <String>['ph1']);
    expect(await ctl.flush(), isTrue);
    await ctl.reload();
    expect(state().rooms, hasLength(1), reason: 'الأوضة ضاعت بعد رفع الصور');
    expect(state().photosOf(0).map((p) => p.id), <String>['ph1']);

    // ٣ · ملاحظات الصور.
    ctl.setPhotoNote('ph1', 'الصورة دي للحيطة الشمال');
    expect(await ctl.flush(), isTrue);
    await ctl.reload();
    expect(state().photosOf(0).single.note, 'الصورة دي للحيطة الشمال');

    // ٤ · المكان: صورة المكان + الجاهزية.
    store.addPhotoRow('ph2', kind: 'place');
    ctl.setPlacePhoto(0, 'ph2');
    ctl.setPlaceReady(0, 'ready');
    expect(await ctl.flush(), isTrue);
    await ctl.reload();
    expect(state().room(0).placeReady, 'ready');
    expect(state().room(0).placePhotoId, 'ph2');

    // ٥ · الأسئلة.
    ctl.setStyle(0, 'modern');
    ctl.toggleNeed(0, 'storage');
    expect(await ctl.flush(), isTrue);
    await ctl.reload();
    expect(state().room(0).style, 'modern');
    expect(state().room(0).needs, contains('storage'));

    // ٦ · المقاسات.
    ctl.setField(0, 'width', 320, 'manual');
    expect(await ctl.flush(), isTrue);
    await ctl.reload();
    final width = state().room(0).fields['width'] as Map<String, dynamic>;
    expect(width['value_cm'], 320);

    // ٧ · الأولويات والميزانية.
    ctl.setPriorities(<String>['quality']);
    ctl.setBudget(band: 'mid', min: 20000, max: 40000);
    expect(await ctl.flush(), isTrue);
    await ctl.reload();
    expect(state().project.priorities, <String>['quality']);
    expect(state().project.budgetBand, 'mid');

    // ٨ · المراجعة: الأوضة واللي فيها لسه موجودين، ومفيش خطأ حفظ.
    expect(state().rooms, hasLength(1));
    expect(state().room(0).photoIds, <String>['ph1']);
    expect(state().error, isNull);
    expect(state().save, isNot(JourneySave.failed));
  });

  test('قراءة بترجع طلب من غير أوض مش بتمسح الأوضة من الحالة', () async {
    await pickBedroom();
    // السيرفر رجّع الطلب من غير الأوض (حفظ ضاع مثلًا).
    store.doc = <String, dynamic>{...store.doc, 'rooms': <dynamic>[]};
    final savesBefore = store.roomSaves;
    await ctl.reload();
    expect(state().rooms, hasLength(1), reason: 'الأوضة اتمسحت من الحالة');
    // وبترجع تتحفظ تاني لوحدها بعد مهلة الحفظ العادية.
    await Future<void>.delayed(
        JourneyController.saveDelay + const Duration(milliseconds: 100));
    expect(store.roomSaves, greaterThan(savesBefore));
  });
}
