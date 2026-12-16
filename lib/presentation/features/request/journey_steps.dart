// مصدر واحد لكل خطوات الرحلة.
//
// قبل الملف ده كان فيه تلات تعريفات لخطوات نفس الطلب (٥ و٥ و٨) وكل شاشة
// بتختار تعريفها، وشريط الخطوات بيغلط من أول شاشة بره الشِل. دلوقتي:
// كل الخطوات بتتبني من [JourneyPlan] هنا، وكل شاشة بتسأل نفس السؤال:
// «أنا فين في الطلب ده؟» — ومحدش بيحسب الشريط بنفسه.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'full_furnishing_journey.dart';
import 'order_steps.dart';

/// مرحلة الخطوة: اختيار الأوض، جوه أوضة، أو خطوة على مستوى الطلب كله.
enum JourneyPhase { roomPick, room, project }

/// خطوة واحدة في الرحلة: مفتاحها، اسمها اللي على الشريط، ومكانها.
class JourneyStop {
  const JourneyStop({
    required this.key,
    required this.label,
    required this.phase,
    this.roomIndex,
    this.roomStep,
  });

  /// مفتاح ثابت للخطوة. مش نفس اسم الراوت: شاشة ملاحظات الأوضة
  /// (room-notes) وشاشة ملاحظاتك وموعدك (visit) ليهم نفس آخر قطعة في
  /// المسار، فالمفتاح هو اللي بيفرّق.
  final String key;

  /// الاسم اللي بيتكتب في الهيدر وعلى الشريط.
  final String label;

  final JourneyPhase phase;

  /// رقم الأوضة من الصفر — null في خطوات الطلب.
  final int? roomIndex;

  /// رقم الخطوة جوه الأوضة من ١ لـ٥ — null في خطوات الطلب.
  final int? roomStep;

  bool get isRoom => phase == JourneyPhase.room;
}

/// كل خطوات الطلب بالترتيب، لأي وضع ولأي عدد أوض.
///
/// - طلب أوضة واحدة: ١٠ خطوات — التصميم، ملاحظاتك، المكان، الأوضة،
///   الأسئلة، المقاسات، الملاحظات، الأولويات والميزانية، ملاحظاتك وموعدك،
///   المراجعة.
/// - فرش أثاث كامل: الأوض، وبعدها ٥ خطوات لكل أوضة بالترتيب اللي العميل
///   اختاره، وبعدهم نفس التلات خطوات الأخيرة. شريط واحد على الطلب كله
///   وبيمشي للأمام ومش بيرجع لأول أوضة.
class JourneyPlan {
  const JourneyPlan({required this.mode, required this.roomCount});

  final OrderJourneyMode mode;

  /// عدد الأوض المختارة. أقل من واحد بيتعامل كواحد.
  final int roomCount;

  bool get isSingle => mode == OrderJourneyMode.single;

  int get rooms => roomCount < 1 ? 1 : roomCount;

  // مفاتيح الخطوات — الشاشات بتسأل بيها، مش بأسماء الراوت.
  static const String designKey = 'design';
  static const String photoNotesKey = 'photo-notes';
  static const String placeKey = 'place';
  static const String roomsKey = 'rooms';
  static const String questionsKey = 'questions';
  static const String sizeKey = 'size';
  static const String roomNotesKey = 'room-notes';
  static const String budgetKey = 'budget';
  static const String visitKey = 'visit';
  static const String reviewKey = 'review';

  /// أسماء خطوات الأوضة الخمسة، بالترتيب.
  static const List<String> roomStepLabels = <String>[
    'الصور',
    'المكان',
    'الأسئلة',
    'المقاسات',
    'الملاحظات',
  ];

  /// مفاتيح خطوات الأوضة الخمسة، بنفس الترتيب.
  static const List<String> roomStepKeys = <String>[
    designKey,
    placeKey,
    questionsKey,
    sizeKey,
    roomNotesKey,
  ];

  /// أول رقم في مسار الأوضة. مكان الأوضة في المسار = رقم الأوضة من الصفر.
  static int? roomIndexOfRoute(String raw) => int.tryParse(raw);

  /// قايمة الخطوات كاملة. مفيش أي حساب خطوات برا الدالة دي.
  List<JourneyStop> get stops {
    if (isSingle) {
      return const <JourneyStop>[
        JourneyStop(
          key: designKey,
          label: 'التصميم',
          phase: JourneyPhase.room,
          roomIndex: 0,
          roomStep: 1,
        ),
        JourneyStop(
          key: photoNotesKey,
          label: 'ملاحظاتك',
          phase: JourneyPhase.project,
        ),
        JourneyStop(
          key: placeKey,
          label: 'المكان',
          phase: JourneyPhase.room,
          roomIndex: 0,
          roomStep: 2,
        ),
        JourneyStop(
          key: roomsKey,
          label: 'الأوضة',
          phase: JourneyPhase.roomPick,
        ),
        JourneyStop(
          key: questionsKey,
          label: 'الأسئلة',
          phase: JourneyPhase.room,
          roomIndex: 0,
          roomStep: 3,
        ),
        JourneyStop(
          key: sizeKey,
          label: 'المقاسات',
          phase: JourneyPhase.room,
          roomIndex: 0,
          roomStep: 4,
        ),
        JourneyStop(
          key: roomNotesKey,
          label: 'الملاحظات',
          phase: JourneyPhase.room,
          roomIndex: 0,
          roomStep: 5,
        ),
        JourneyStop(
          key: budgetKey,
          label: 'الأولويات والميزانية',
          phase: JourneyPhase.project,
        ),
        JourneyStop(
          key: visitKey,
          label: 'ملاحظاتك وموعدك',
          phase: JourneyPhase.project,
        ),
        JourneyStop(
          key: reviewKey,
          label: 'المراجعة',
          phase: JourneyPhase.project,
        ),
      ];
    }
    final out = <JourneyStop>[
      const JourneyStop(
        key: roomsKey,
        label: 'الأوض',
        phase: JourneyPhase.roomPick,
      ),
    ];
    for (var r = 0; r < rooms; r++) {
      for (var s = 0; s < roomStepLabels.length; s++) {
        out.add(
          JourneyStop(
            key: roomStepKeys[s],
            label: roomStepLabels[s],
            phase: JourneyPhase.room,
            roomIndex: r,
            roomStep: s + 1,
          ),
        );
      }
    }
    out.addAll(
      const <JourneyStop>[
        JourneyStop(
          key: budgetKey,
          label: 'الأولويات والميزانية',
          phase: JourneyPhase.project,
        ),
        JourneyStop(
          key: visitKey,
          label: 'ملاحظاتك وموعدك',
          phase: JourneyPhase.project,
        ),
        JourneyStop(
          key: reviewKey,
          label: 'المراجعة',
          phase: JourneyPhase.project,
        ),
      ],
    );
    return out;
  }

  /// الشريط اللي بيتعرض تحت الهيدر: اسم لكل خطوة في الطلب كله.
  OrderSteps get bar => OrderSteps(<String>[
        for (final stop in stops) stop.label,
      ]);

  /// رقم الخطوة (يبدأ من ١) لمفتاح وشاشة أوضة معينة.
  /// مش لاقي الخطوة؟ بنرجع آخر خطوة بدل رقم غلط على الشاشة.
  int stepOf(String key, {int room = 0}) {
    final list = stops;
    for (var i = 0; i < list.length; i++) {
      final stop = list[i];
      if (stop.key != key) continue;
      if (stop.isRoom && stop.roomIndex != room) continue;
      return i + 1;
    }
    return list.isEmpty ? 1 : list.length;
  }

  /// الخطوة اللي بعد الخطوة دي — الشاشات بتمشي بيها بدل ما تكتب المسار بإيدها.
  JourneyStop? nextOf(String key, {int room = 0}) {
    final list = stops;
    final current = stepOf(key, room: room);
    if (current >= list.length) return null;
    return list[current];
  }

  /// اسم الخطوة اللي بعد دي، للزرار («كمّل · التالي: المكان»).
  String nextLabelOf(String key, {int room = 0}) {
    final next = nextOf(key, room: room);
    return next == null ? '' : next.label;
  }
}

/// خطة الرحلة للطلب ده، مقروءة من الطلب المحفوظ (وضع + عدد أوض).
final journeyPlanProvider = FutureProvider.family<JourneyPlan, String>(
  (ref, requestId) async {
    final request = await ref.watch(roomRequestProvider(requestId).future);
    final mode = modeOf(request, ref.read(fullFurnishingProvider).mode);
    final rooms = roomsOf(request).length;
    return JourneyPlan(mode: mode, roomCount: rooms < 1 ? 1 : rooms);
  },
);

/// خطة الرحلة للعرض في شاشة: من الطلب المحفوظ لو اتقرا، وإلا من الذاكرة.
/// بتتحط في build عشان rebuild يتبع تغيّر الطلب أو الذاكرة.
JourneyPlan journeyPlanOf(WidgetRef ref, String? requestId) {
  if (requestId != null && requestId.isNotEmpty && requestId != 'new') {
    final plan = ref.watch(journeyPlanProvider(requestId)).valueOrNull;
    if (plan != null) return plan;
  }
  final state = ref.watch(fullFurnishingProvider);
  return JourneyPlan(
    mode: state.mode,
    roomCount: state.picked.isEmpty ? 1 : state.picked.length,
  );
}

/// نفس الخطة من غير ما نستنى الطلب — للشاشات اللي مش خطوة في الرحلة
/// (زي متابعة الطلب أو مشاركة الطلب) واللي الشريط فيها مخفي أصلاً.
const JourneyPlan emptyJourneyPlan =
    JourneyPlan(mode: OrderJourneyMode.single, roomCount: 1);

/// أول خطوة ناقصة في الطلب — المكان اللي العميل بيرجعله لو قفل التطبيق
/// أو فتح المسودة من «طلباتي». دالة صافية على الطلب المحفوظ، فبتتختبر.
String resumeLeafFor(Map<String, dynamic> request) {
  final rooms = roomsOf(request);
  if (rooms.isEmpty) return 'room/0/camera';
  for (var i = 0; i < rooms.length; i++) {
    final fields = rooms[i]['fields'];
    final hasFields = fields is Map && fields.isNotEmpty;
    final notes = (rooms[i]['notes'] as String?)?.trim() ?? '';
    if (!hasFields || notes.isEmpty) return 'room/$i/questions';
  }
  final priorities = request['priorities'];
  final hasPriorities = priorities is List && priorities.isNotEmpty;
  final band = request['budget_band'];
  if (!hasPriorities && (band == null || band == 'undecided')) return 'budget';
  final notes = (request['notes'] as String?)?.trim() ?? '';
  if (notes.isEmpty) return 'notes';
  return 'review';
}

/// نفس الحاجة، بس مسار كامل جاهز للـ push.
String resumeRouteFor(Map<String, dynamic> request) {
  final id = request['id'];
  return '/request/$id/${resumeLeafFor(request)}';
}
