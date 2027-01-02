// flush() قبل الإرسال: نجاح بيتمم، وفشل بيرجّع false وبيحط رسالة في lastError
// عشان الشاشة تقولها للعميل بدل ما تبعت طلب ناقص.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models.dart';
import 'package:omran/presentation/features/new_request/journey_controller.dart';

class _OkStore implements JourneyStore {
  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) async =>
      <String, dynamic>{'id': requestId, 'status': 'draft'};

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) async =>
      const <RequestPhoto>[];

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
    String? finishTime,
  }) async {}

  @override
  Future<void> savePhotoNote(String photoId, String? note) async {}
}

class _FailingStore extends _OkStore {
  @override
  Future<void> saveProject(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
  }) async =>
      throw StateError('network down');
}

Future<(ProviderContainer, JourneyController)> _controller(
  WidgetTester tester,
  JourneyStore store,
) async {
  final container = ProviderContainer(
    overrides: [journeyStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  final ctl = container.read(journeyControllerProvider('r1').notifier);
  await ctl.load();
  return (container, ctl);
}

void main() {
  testWidgets('الحفظ بينجح: flush بيرجّع true ومفيش رسالة خطأ', (tester) async {
    final (_, ctl) = await _controller(tester, _OkStore());
    ctl.setPriorities(<String>['quality']);
    final ok = await ctl.flush();
    expect(ok, isTrue);
    expect(ctl.lastError, isNull);
  });

  testWidgets('الحفظ بيفشل: flush بيرجّع false وبيحط رسالة', (tester) async {
    final (container, ctl) = await _controller(tester, _FailingStore());
    ctl.setPriorities(<String>['quality']);
    final ok = await ctl.flush();
    expect(ok, isFalse);
    expect(ctl.lastError, isNotNull);
    // فشل الحفظ بيجدول إعادة محاولة بعد ٥ ثواني؛ بنقفل الكنترولر قبل نهاية
    // التست عشان التايمر ما يفضلش معلّق.
    container.dispose();
  });
}
