// تسليم المسودة من اختيار الأوضة لكاميرا الصور.
//
// الاختيار بيتسجل في الكنترولر، والقراءة من السيرفر بتحصل في نفس اللحظة.
// لو القراءة رجعت بعد ما العميل اختار، أوضة العميل مش بتضيع.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models.dart';
import 'package:omran/presentation/features/new_request/room_journey.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';

/// مخزن وهمي: القراءة بتستنى [gate]، والحفظ بيتسجل.
class _SlowStore implements JourneyStore {
  final Completer<void> gate = Completer<void>();
  final List<List<Map<String, dynamic>>> roomSaves =
      <List<Map<String, dynamic>>>[];
  final List<List<String>> removedKeys = <List<String>>[];
  int fetches = 0;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async {
    fetches++;
    await gate.future;
    return <String, dynamic>{
      'id': requestId,
      'status': 'draft',
      'rooms': <dynamic>[],
    };
  }

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async {
    await gate.future;
    return <RequestPhoto>[];
  }

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
    roomSaves.add(rooms);
    removedKeys.add(removedRoomKeys);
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

ProviderContainer _container(JourneyStore store) {
  final container = ProviderContainer(
    overrides: <Override>[journeyStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('أوضة اتاختارت قبل ما القراءة تخلص بتتحفظ ومبتضيعش', () async {
    final store = _SlowStore();
    final container = _container(store);
    // نفس ترتيب شاشة اختيار الأوضة: الكنترولر بيتعمل، الاختيار بيتسجل،
    // وبعدها بنستنى الحفظ — والقراءة لسه راجعة.
    final ctl = container.read(journeyControllerProvider('r1').notifier);
    ctl.pickRoom(
      const PickedRoom(
        roomKey: 'bedroom',
        categoryId: 'cat-bedroom',
        nameAr: 'أوضة نوم',
      ),
    );
    final saving = ctl.flush();
    store.gate.complete();
    expect(await saving, isTrue);

    expect(store.roomSaves, hasLength(1),
        reason: 'الحفظ لازم يستنى القراءة ويكتب الأوضة');
    expect(store.roomSaves.single.single['room_key'], 'bedroom');
    expect(container.read(journeyControllerProvider('r1')).rooms, hasLength(1));
  });

  test('نداءين قراءة مع بعض: التاني بيستنى نفس القراءة', () async {
    final store = _SlowStore();
    final container = _container(store);
    final ctl = container.read(journeyControllerProvider('r1').notifier);

    final first = ctl.load();
    await Future<void>.delayed(Duration.zero);

    var done = false;
    final second = ctl.load().then((_) => done = true);
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse, reason: 'لسه مفيش قراءة خلصت');

    store.gate.complete();
    await Future.wait(<Future<void>>[first, second]);
    expect(done, isTrue);
    expect(container.read(journeyControllerProvider('r1')).loaded, isTrue);
  });

  test('قراءة فاشلة بتقول السبب الحقيقي مش «الأوضة مش موجودة»', () async {
    final container = ProviderContainer(
      overrides: <Override>[
        journeyStoreProvider.overrideWithValue(_BrokenStore()),
      ],
    );
    addTearDown(container.dispose);
    final ctl = container.read(journeyControllerProvider('r1').notifier);
    await ctl.load();
    final state = container.read(journeyControllerProvider('r1'));
    expect(state.loaded, isTrue);
    expect(state.readFailed, isTrue);
    expect(state.error, isNotNull);
  });
}

class _BrokenStore extends _SlowStore {
  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async {
    throw StateError('network down');
  }
}
