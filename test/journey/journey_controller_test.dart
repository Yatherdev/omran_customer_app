// اختبارات المرحلة ١: الكنترولر لوحده، من غير شاشات ولا شبكة.
//
// شغّلها بـ: flutter test test/journey/journey_controller_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models.dart';
import 'package:omran/presentation/features/new_request/room_journey.dart'
    show PickedRoom;
import 'package:omran/presentation/features/new_request/journey_controller.dart';
import 'package:omran/presentation/features/new_request/journey_steps.dart';

/// مخزن وهمي: بيسجّل كل حفظ، وبيقدر يفشل عن قصد.
class FakeStore implements JourneyStore {
  Map<String, dynamic>? request;
  List<RequestPhoto> photos = <RequestPhoto>[];

  final List<List<Map<String, dynamic>>> roomSaves =
      <List<Map<String, dynamic>>>[];
  final List<Map<String, dynamic>> projectSaves = <Map<String, dynamic>>[];
  final List<List<String>> removedSaves = <List<String>>[];
  final Map<String, String?> noteSaves = <String, String?>{};

  bool fail = false;

  /// كود خطأ محدّد من السيرفر (زي category_required).
  String? failWith;
  int saves = 0;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async => request;

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async => photos;

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
    if (failWith != null) throw StateError(failWith!);
    if (fail) throw StateError('offline');
    saves++;
    roomSaves.add(rooms);
    removedSaves.add(removedRoomKeys);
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
    if (fail) throw StateError('offline');
    saves++;
    projectSaves.add(<String, dynamic>{
      'priorities': priorities,
      'budget_band': budgetBand,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
    });
  }

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {
    if (fail) throw StateError('offline');
    noteSaves[photoId] = note;
  }
}

Map<String, dynamic> _savedRequest() => <String, dynamic>{
      'id': 'r1',
      'category_id': 'cat-bedroom',
      'priorities': <String>['جودة'],
      'budget_band': 'mid',
      'rooms': <Map<String, dynamic>>[
        <String, dynamic>{
          'room_key': 'bedroom',
          'category_id': 'cat-bedroom',
          'name_ar': 'أوضة نوم',
          'notes': 'باب على الشمال',
          'needs': <String>['سرير'],
          'photo_ids': <String>['p1'],
          'place_ready': 'ready',
          'fields': <String, dynamic>{
            'room_length': <String, dynamic>{'value_cm': 400, 'source': 'manual'},
          },
        },
      ],
    };

void main() {
  late FakeStore store;
  late ProviderContainer container;

  setUp(() {
    store = FakeStore()..request = _savedRequest();
    container = ProviderContainer(
      overrides: <Override>[
        journeyStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<JourneyController> boot() async {
    final controller =
        container.read(journeyControllerProvider('r1').notifier);
    await pumpEventQueue();
    return controller;
  }

  group('القراءة', () {
    test('الطلب بيتقرا مرة واحدة والأوض بتتحول لحالة', () async {
      final c = await boot();
      final s = container.read(journeyControllerProvider('r1'));
      expect(s.loaded, isTrue);
      expect(s.rooms.length, 1);
      expect(s.rooms.first.nameAr, 'أوضة نوم');
      expect(s.rooms.first.needs, <String>['سرير']);
      expect(s.categoryId, 'cat-bedroom');
      expect(s.project.priorities, <String>['جودة']);
      expect(c, isNotNull);
    });
  });

  group('الحمولة', () {
    test('toJson بيطلع نفس شكل الحمولة اللي الـRPC بتقراه', () async {
      await boot();
      final payload =
          container.read(journeyControllerProvider('r1')).rooms.first.toJson();
      expect(payload['room_key'], 'bedroom');
      expect(payload['category_id'], 'cat-bedroom');
      expect(payload['name_ar'], 'أوضة نوم');
      expect(payload['notes'], 'باب على الشمال');
      expect(payload['needs'], <String>['سرير']);
      expect(payload['photo_ids'], <String>['p1']);
      expect(payload['place_ready'], 'ready');
      expect(
        (payload['fields'] as Map)['room_length'],
        <String, dynamic>{'value_cm': 400, 'source': 'manual'},
      );
    });

    test('كتابة الأسئلة بعدين المقاسات: الاتنين في الحمولة', () async {
      final c = await boot();
      c.setNeeds(0, <String>['سرير', 'دولاب']);
      c.setField(0, 'room_length', 420, 'manual');
      await c.flush();
      final sent = store.roomSaves.last.first;
      expect(sent['needs'], <String>['سرير', 'دولاب']);
      expect(
        (sent['fields'] as Map)['room_length'],
        <String, dynamic>{
          'label': null,
          'value_cm': 420,
          'source': 'manual',
        },
      );
      // اللي كان محفوظ قبل كده مالمسوش.
      expect(sent['notes'], 'باب على الشمال');
    });

    test('شاشتين بيكتبوا: آخر حفظ فيه كتابة الاتنين', () async {
      final c = await boot();
      c.setRoomNotes(0, 'ملاحظة جديدة');
      c.setPriorities(<String>['جودة', 'سعر']);
      await c.flush();
      expect(store.roomSaves.last.first['notes'], 'ملاحظة جديدة');
      expect(store.projectSaves.last['priorities'], <String>['جودة', 'سعر']);
    });
  });

  group('الأوض: مفيش مسح غير بقرار', () {
    test('أوضة محفوظة ومش مختارة بتفضل', () async {
      final c = await boot();
      c.pickRoom(
        const PickedRoom(
          roomKey: 'dining',
          categoryId: 'cat-dining',
          nameAr: 'سفرة',
        ),
      );
      expect(c.state.rooms.map((r) => r.roomKey), <String>['bedroom', 'dining']);
    });

    test('العميل شال أوضة بنفسه: بتتشال وبتتبعت للسيرفر', () async {
      final c = await boot();
      c.removeRoom('bedroom');
      expect(c.state.rooms, isEmpty);
      await c.flush();
      expect(store.removedSaves.last, <String>['bedroom']);
    });

    test('نفس الأوضة مرتين مابتتكررش', () async {
      final c = await boot();
      c.pickRoom(
        const PickedRoom(
          roomKey: 'bedroom',
          categoryId: 'cat-bedroom',
          nameAr: 'أوضة نوم',
        ),
      );
      expect(c.state.rooms.length, 1);
    });
  });

  group('الحفظ', () {
    test('عشر تغييرات ورا بعض = حفظ واحد', () async {
      final c = await boot();
      for (var i = 0; i < 10; i++) {
        c.setRoomNotes(0, 'نسخة $i');
      }
      await Future<void>.delayed(
        JourneyController.saveDelay + const Duration(milliseconds: 150),
      );
      expect(store.roomSaves.length, 1);
      expect(store.roomSaves.single.first['notes'], 'نسخة 9');
    });

    test('flush فاشل: الحالة بتفضل كاملة والبيانات في الذاكرة', () async {
      final c = await boot();
      c.setRoomNotes(0, 'مش عايز أضيع ده');
      store.fail = true;
      final ok = await c.flush();
      expect(ok, isFalse);
      expect(c.state.save, JourneySave.failed);
      expect(c.state.rooms.first.notes, 'مش عايز أضيع ده');

      // رجع النت: المحاولة التانية بتحفظ نفس الكتابة.
      store.fail = false;
      expect(await c.retry(), isTrue);
      expect(store.roomSaves.last.first['notes'], 'مش عايز أضيع ده');
    });

    test('flush ناجح: الحالة saved', () async {
      final c = await boot();
      c.setRoomNotes(0, 'تمام');
      expect(await c.flush(), isTrue);
      expect(c.state.save, JourneySave.saved);
    });

    test('ملاحظة صورة بتتحفظ على صورتها', () async {
      store.photos = <RequestPhoto>[
        const RequestPhoto(
          id: 'p1',
          requestId: 'r1',
          slotKey: null,
          kind: 'reference',
          storagePath: 'x.jpg',
        ),
      ];
      final c = await boot();
      c.setPhotoNote('p1', 'ده السرير اللي عاجبني');
      await c.flush();
      expect(store.noteSaves['p1'], 'ده السرير اللي عاجبني');
    });
  });

  group('اختيار قبل وجود مسودة', () {
    test('أوضتين قبل أي مسودة: الاتنين في الحالة ومفيش حفظ', () async {
      final c = container.read(journeyControllerProvider('new').notifier);
      await pumpEventQueue();
      c.pickRoom(
        const PickedRoom(
          roomKey: 'bedroom',
          categoryId: 'cat-bedroom',
          nameAr: 'أوضة نوم',
        ),
      );
      c.pickRoom(
        const PickedRoom(
          roomKey: 'dining',
          categoryId: 'cat-dining',
          nameAr: 'سفرة',
        ),
      );
      final s = container.read(journeyControllerProvider('new'));
      expect(s.rooms.length, 2);
      expect(s.rooms.map((r) => r.roomKey), <String>['bedroom', 'dining']);
      // مفيش مسودة = مفيش كتابة على السيرفر.
      expect(store.saves, 0);
    });
  });

  group('القسم على السيرفر', () {
    test('السيرفر رجّع category_required: رسالة واضحة ومفيش إعادة محاولة',
        () async {
      final c = await boot();
      store.failWith = 'category_required_for_room';
      c.setRoomNotes(0, 'أي حاجة');
      expect(await c.flush(), isFalse);
      expect(c.state.save, JourneySave.failed);
      expect(c.state.error, contains('قسم'));
    });

    test('الطلب اتقفل بعد الإرسال: رسالة واضحة ومفيش إعادة محاولة',
        () async {
      final c = await boot();
      store.failWith = 'request_locked';
      c.setRoomNotes(0, 'أي حاجة');
      expect(await c.flush(), isFalse);
      expect(c.state.save, JourneySave.failed);
      expect(c.state.error, contains('اتقفل'));
      expect(await c.flush(), isFalse);
      expect(c.state.save, JourneySave.failed);
    });

    test('الشاشة بتبعت اسم الأوضة دايمًا — القسم مش شرط من العميل', () async {
      await boot();
      final payload =
          container.read(journeyControllerProvider('r1')).rooms.first.toJson();
      expect(payload['name_ar'], 'أوضة نوم');
      expect(payload.containsKey('category_id'), isTrue);
    });
  });

  group('ملاحظات الصور', () {
    test('كنترولر لسه بيحمّل: مفيش صور ومفيش كراش', () {
      final s = container.read(journeyControllerProvider('r1'));
      expect(s.photosOf(0), isEmpty);
      expect(s.room(0).nameAr, '');
    });

    test('صور كل أوضة بترجع لوحدها، وأوضة من غير صور بترجع فاضية', () async {
      store.photos = <RequestPhoto>[
        const RequestPhoto(
          id: 'p1',
          requestId: 'r1',
          slotKey: null,
          kind: 'reference',
          storagePath: 'a.jpg',
          roomIndex: 0,
        ),
        const RequestPhoto(
          id: 'p2',
          requestId: 'r1',
          slotKey: null,
          kind: 'reference',
          storagePath: 'b.jpg',
          roomIndex: 1,
        ),
      ];
      await boot();
      final s = container.read(journeyControllerProvider('r1'));
      expect(s.photosOf(0).map((p) => p.id), <String>['p1']);
      expect(s.photosOf(1).map((p) => p.id), <String>['p2']);
      expect(s.photosOf(5), isEmpty);
    });
  });

  group('العدّاد', () {
    test('بيعد خطوات الشريط، والخطوة بتتحسب لما يكون فيها محتوى', () async {
      await boot();
      final s = container.read(journeyControllerProvider('r1'));
      const plan = JourneyPlan();
      final p = journeyProgress(s, plan);
      // نفس عدد خطوات الشريط.
      expect(p.total, JourneyPlan.stops.length);
      // الفيكستشر فيه: أوضة بقسمها، صور، مكان، أسئلة، مقاسات، ملاحظات،
      // أولويات وميزانية = ٦ خطوات. الناقص: ملاحظات الصور، والمراجعة
      // (مبتتحسبش غير بعد الإرسال).
      expect(p.done, 6);
      expect(p.done, lessThan(p.total));
    });
  });

  group('الميزانية', () {
    test('المبلغ اللي بيتكتب بيتحفظ', () async {
      final c = await boot();
      c.setBudget(band: 'mid', min: 50000, max: 80000);
      await c.flush();
      expect(store.projectSaves.last['budget_min'], 50000);
      expect(store.projectSaves.last['budget_max'], 80000);
      expect(store.projectSaves.last['budget_band'], 'mid');
    });

    test('مسح الخانات بيمسح المحفوظ مش بيسيبه', () async {
      final c = await boot();
      c.setBudget(band: 'mid', min: 50000, max: 80000);
      await c.flush();
      // العميل مسح «من / إلى» ورجع لشريحة تانية.
      c.setBudget(band: 'undecided', min: null, max: null);
      await c.flush();
      expect(store.projectSaves.last['budget_min'], isNull);
      expect(store.projectSaves.last['budget_max'], isNull);
      expect(store.projectSaves.last['budget_band'], 'undecided');
    });
  });

  group('صورة المكان', () {
    test('بينفع تتشال بعد ما اتحفظت', () async {
      final c = await boot();
      c.setPlacePhoto(0, 'ph1');
      await c.flush();
      expect(store.roomSaves.last.first['place_photo_id'], 'ph1');
      c.setPlacePhoto(0, null);
      await c.flush();
      expect(store.roomSaves.last.first.containsKey('place_photo_id'), isFalse);
    });
  });
}
