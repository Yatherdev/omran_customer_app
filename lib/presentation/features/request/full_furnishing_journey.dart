// حالة رحلة «فرش أثاث كامل».
// الاختيار والإجابات الحقيقية محفوظين في الطلب نفسه (requests.rooms)؛
// اللي هنا بس رقم الطلب والاختيار اللي على الشاشة.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_tokens.dart';
import 'order_steps.dart';
import '../../../core/error_log.dart';

/// أوضة اختارها العميل. ترتيبها في اللستة هو ترتيب مشيها في الرحلة.
class PickedRoom {
  const PickedRoom({
    required this.roomKey,
    required this.categoryId,
    required this.nameAr,
  });

  /// مفتاح الأوضة الثابت: bedroom، dressing، kitchen … الأوضتين ليهم نفس
  /// القسم في الداتابيز، فالمفتاح هو اللي بيفرّق بينهم.
  final String roomKey;
  final String categoryId;
  final String nameAr;
}

/// وضع الرحلة: طلب أوضة واحدة، أو فرش أثاث كامل بأكتر من أوضة.
enum OrderJourneyMode { single, full }

/// الطلب اللي الرحلة شغالة عليه، والأوض المختارة دلوقتي.
class FullFurnishingState {
  const FullFurnishingState({
    this.requestId,
    this.picked = const <PickedRoom>[],
    this.mode = OrderJourneyMode.full,
  });

  final String? requestId;
  final List<PickedRoom> picked;
  final OrderJourneyMode mode;
}

/// رقم الطلب والاختيار، في مكان واحد يقراه كل شاشة في الرحلة.
final fullFurnishingProvider =
    StateProvider<FullFurnishingState>((ref) => const FullFurnishingState());

/// أوض الطلب المحفوظ، بالترتيب اللي العميل اختارها بيه.
/// بترجع لستة فاضية لو الطلب لسه ما اتحفظش، مش null.
List<Map<String, dynamic>> roomsOf(Map<String, dynamic>? request) {
  final raw = request?['rooms'];
  if (raw is! List) return <Map<String, dynamic>>[];
  return <Map<String, dynamic>>[
    for (final row in raw)
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

/// الوضع الفعلي: من العمود المحفوظ على الطلب.
/// NULL أو قيمة غير معروفة = طلب قديم → بنرجع للوضع اللي في الذاكرة
/// (نفس سلوك النهارده) من غير أي تخمين ومن غير ما نكتب حاجة.
OrderJourneyMode modeOf(
  Map<String, dynamic>? request,
  OrderJourneyMode fallback,
) {
  final raw = request?['journey_mode'];
  if (raw == 'single') return OrderJourneyMode.single;
  if (raw == 'full') return OrderJourneyMode.full;
  return fallback;
}

/// وضع الرحلة مقروء من الطلب المحفوظ — مش من الذاكرة. الذاكرة بتفضل
/// هي الاحتياطي لحد ما الطلب يتقرا (وللطلبات القديمة اللي وضعها NULL).
final journeyModeProvider = FutureProvider.family<OrderJourneyMode, String>(
  (ref, requestId) async {
    final request = await ref.watch(roomRequestProvider(requestId).future);
    return modeOf(request, ref.read(fullFurnishingProvider).mode);
  },
);

/// الوضع للعرض في شاشة: من الطلب المحفوظ لو اتقرا، وإلا من الذاكرة.
/// بيتحط في build عشان rebuild يتبع تغيّر الطلب أو الذاكرة.
OrderJourneyMode journeyModeOf(WidgetRef ref, String? requestId) {
  if (requestId != null && requestId.isNotEmpty) {
    final mode =
        ref.watch(journeyModeProvider(requestId)).valueOrNull;
    if (mode != null) return mode;
  }
  return ref.watch(fullFurnishingProvider).mode;
}

/// أوضة جديدة بحقولها الفاضية. الشاشات بتملاها بعدين.
Map<String, dynamic> emptyRoom(PickedRoom room) => <String, dynamic>{
      'room_key': room.roomKey,
      'category_id': room.categoryId,
      'name_ar': room.nameAr,
      'notes': '',
      'fields': <String, dynamic>{},
      'needs': <String>[],
      'photo_ids': <String>[],
    };

/// بيبني لستة الأوض اللي هتتحفظ، من غير ما يضيع شغل اتعمل قبل كده:
/// أي أوضة ليها نفس المفتاح بتاخد إجاباتها القديمة زي ما هي.
List<Map<String, dynamic>> roomsFor(
  List<PickedRoom> picked,
  List<Map<String, dynamic>> previous,
) {
  final byKey = <String, Map<String, dynamic>>{
    for (final row in previous)
      if (row['room_key'] is String) row['room_key'] as String: row,
  };
  return <Map<String, dynamic>>[
    for (final room in picked)
      byKey[room.roomKey] != null
          ? Map<String, dynamic>.from(byKey[room.roomKey]!)
          : emptyRoom(room),
  ];
}

/// الطلب وأوضه وأوضة واحدة منه، جاهزين للعرض.
/// لو الأوضة مش موجودة، فيه error بجملة مفهومة بدل شاشة فاضية.
class RoomLoad {
  const RoomLoad({
    required this.requestId,
    required this.rooms,
    required this.index,
    this.error,
  });

  final String requestId;
  final List<Map<String, dynamic>> rooms;
  final int index;
  final String? error;

  bool get ok => error == null;

  Map<String, dynamic> get room => rooms[index];

  String get name => (rooms[index]['name_ar'] as String?) ?? '';

  int get total => rooms.length;

  /// رقم الأوضة اللي العميل بيشوفه: ١، ٢، ٣.
  int get number => index + 1;

  bool get hasNext => index + 1 < rooms.length;

  String get nextName =>
      hasNext ? ((rooms[index + 1]['name_ar'] as String?) ?? '') : '';

  /// «أوضة ٢ من ٣ · الصور» — الرقم من اللستة، مش مكتوب بإيد.
  String position(String step) =>
      'أوضة ${arDigits(number)} من ${arDigits(total)} · $step';
}

/// موقع الأوضة اللي الشاشة شغالة عليها: رقمها من كام، واسمها.
/// الأرقام من الطلب المحفوظ، مش مكتوبة بإيد.
RoomProgress progressOf(RoomLoad load) => RoomProgress(
      index: load.index + 1,
      total: load.rooms.length,
      name: load.name,
    );

/// الطلب المحفوظ، بيتقرا مرة واحدة وكل شاشات الرحلة بتقرا منه.
/// مفيش شاشة بتعمل fetch لوحدها، فمفيش انتظار جديد مع كل خطوة.
final roomRequestProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, requestId) async {
  try {
    return await ref.read(requestRepositoryProvider).fetchRequest(requestId);
  } catch (e) {
    logError('full_furnishing_journey.roomRequestProvider', e);
    return null;
  }
});

/// بيبني RoomLoad من طلب مقروء. null أو أوضة بره النطاق بيرجع error.
RoomLoad roomLoadFromRequest(
  Map<String, dynamic>? request,
  String requestId,
  int index,
) {
  if (request == null) {
    return RoomLoad(
      requestId: requestId,
      rooms: const <Map<String, dynamic>>[],
      index: index,
      error: 'الطلب مش موجود',
    );
  }
  final rooms = roomsOf(request);
  if (index < 0 || index >= rooms.length) {
    return RoomLoad(
      requestId: requestId,
      rooms: rooms,
      index: index,
      error: 'الأوضة مش موجودة في الطلب',
    );
  }
  return RoomLoad(requestId: requestId, rooms: rooms, index: index);
}

/// بيقرأ الطلب مرة واحدة ويرجّع أوضة واحدة منه.
/// أي حالة ناقصة بترجع error، مش استثناء.
Future<RoomLoad> loadRoom(
  RequestRepository repo,
  String requestId,
  int index,
) async {
  Map<String, dynamic>? request;
  try {
    request = await repo.fetchRequest(requestId);
  } catch (e) {
    logError('full_furnishing_journey.loadRoom', e);
    return RoomLoad(
      requestId: requestId,
      rooms: const <Map<String, dynamic>>[],
      index: index,
      error: 'مش قادرين نحمّل طلبك، جرّب تاني',
    );
  }
  return roomLoadFromRequest(request, requestId, index);
}

/// بيحفظ أوضة واحدة في مكانها، من غير ما يلمس باقي الأوض.
/// بيقرأ الطلب من جديد قبل ما يكتب، عشان شغل أوضة تانية ما يضيعش.
Future<void> saveRoom(
  RequestRepository repo,
  String requestId,
  int index,
  Map<String, dynamic> room,
) async {
  final rooms = roomsOf(await repo.fetchRequest(requestId));
  if (index < 0 || index >= rooms.length) {
    throw StateError('room $index is not in request $requestId');
  }
  rooms[index] = Map<String, dynamic>.from(room);
  await repo.updateFields(requestId, <String, dynamic>{'rooms': rooms});
}

/// الرجوع من أول شاشة في الرحلة: بيرجع لو فيه حاجة تحته، وإلا للرئيسية.
/// لو راوت الرئيسية عندك مش '/', غيّره هنا وبس.
void goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  context.go('/home');
}
