// مصدر واحد لكل خطوات الرحلة.
//
// كل شاشة بتسأل نفس السؤال: «أنا فين في الطلب ده؟»، ومحدش بيحسب الشريط
// أو ترتيب الخطوات بنفسه. الترتيب والأسماء والعدد كله هنا وبس.
//
// الطلب المفرد = نفس سلسلة الفرش الكامل لأوضة واحدة بالحرف: اختيار الأوضة،
// وبعدها ٦ خطوات الأوضة، وبعدهم التلات خطوات الأخيرة. العدد ١٠ في الحالتين.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'full_furnishing_journey.dart';
import 'journey_controller.dart';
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
  /// (room-notes) وشاشة «ملاحظاتك» (notes) ليهم نفس آخر قطعة في المسار،
  /// فالمفتاح هو اللي بيفرّق.
  final String key;

  /// الاسم اللي بيتكتب في الهيدر وعلى الشريط.
  final String label;

  final JourneyPhase phase;

  /// رقم الأوضة من الصفر — null في خطوات الطلب.
  final int? roomIndex;

  /// رقم الخطوة جوه الأوضة من ١ لـ٦، null في خطوات الطلب.
  final int? roomStep;

  bool get isRoom => phase == JourneyPhase.room;
}

/// كل خطوات الطلب بالترتيب، لأي وضع ولأي عدد أوض.
class JourneyPlan {
  const JourneyPlan({
    required this.roomCount,
    this.simple = false,
  });

  /// عدد الأوض المختارة. أقل من واحد بيتعامل كواحد.
  final int roomCount;

  /// قسم «أخرى»: الكارت بيوعد بـ«صورة وملاحظات»، فالرحلة بتبقى صور +
  /// ملاحظات + مراجعة بس — من غير مكان ولا أسئلة ولا مقاسات ولا ميزانية.
  final bool simple;

  /// اسم القسم اللي ليه المسار القصير.
  static const String otherSectionName = 'أخرى';

  static bool isSimpleSection(String? name) =>
      name?.trim() == otherSectionName;

  int get rooms => roomCount < 1 ? 1 : roomCount;

  // مفاتيح الخطوات، الشاشات بتسأل بيها، مش بأسماء الراوت.
  static const String designKey = 'design';
  static const String photoNotesKey = 'photo-notes';
  static const String placeKey = 'place';
  static const String roomsKey = 'rooms';
  static const String questionsKey = 'questions';
  static const String sizeKey = 'size';
  static const String roomNotesKey = 'room-notes';
  static const String budgetKey = 'budget';
  static const String reviewKey = 'review';

  /// أسماء خطوات الأوضة الستة، بالترتيب: تصميم ← ملاحظات الصور ← مكان
  /// ← أسئلة ← مقاسات ← ملاحظات. الترتيب ده متغطي باختبارات
  /// `test/journey/journey_plan_test.dart` — أي تغيير فيه يكسرها.
  static const List<String> roomStepLabels = <String>[
    'الصور',
    'ملاحظات الصور',
    'المكان',
    'الأسئلة',
    'المقاسات',
    'الملاحظات',
  ];

  /// مفاتيح خطوات الأوضة الستة، بنفس الترتيب.
  static const List<String> roomStepKeys = <String>[
    designKey,
    photoNotesKey,
    placeKey,
    questionsKey,
    sizeKey,
    roomNotesKey,
  ];

  /// كل مفاتيح الخطوات المعروفة. أي مفتاح براها غلط وبيبان في وضع
  /// الـdebug بدل ما يعدّي بصمت.
  static const List<String> allKeys = <String>[
    roomsKey,
    designKey,
    photoNotesKey,
    placeKey,
    questionsKey,
    sizeKey,
    roomNotesKey,
    budgetKey,
    reviewKey,
  ];

  /// خطوات أوضة واحدة: الصور، ملاحظات الصور، المكان، الأسئلة، المقاسات،
  /// الملاحظات. نفس الستة في الوضعين، الفرق في عدد الأوض بس.
  static List<JourneyStop> roomStops(int room) => <JourneyStop>[
        for (var s = 0; s < roomStepKeys.length; s++)
          JourneyStop(
            key: roomStepKeys[s],
            label: roomStepLabels[s],
            phase: JourneyPhase.room,
            roomIndex: room,
            roomStep: s + 1,
          ),
      ];

  /// الخطوات اللي على الطلب كله، بتتسأل مرة واحدة بعد آخر أوضة.
  static const List<JourneyStop> projectStops = <JourneyStop>[
    JourneyStop(
      key: budgetKey,
      label: 'الأولويات والميزانية',
      phase: JourneyPhase.project,
    ),
    JourneyStop(
      key: reviewKey,
      label: 'المراجعة',
      phase: JourneyPhase.project,
    ),
  ];

  /// قايمة الخطوات كاملة. مفيش أي حساب خطوات برا الدالة دي.
  ///
  /// الترتيب واحد في الوضعين: اختيار الأوض، وبعدها ٦ خطوات لكل أوضة
  /// بالترتيب اللي العميل اختاره، وبعدهم التلات خطوات الأخيرة.
  /// - فرش أثاث كامل: ١ + ٦×عدد الأوض + ٣.
  /// - طلب مفرد: نفس السلسلة لأوضة واحدة = ١٠ خطوات، والاختيار أول خطوة
  ///   (الطلب المفرد بيفتح على شاشة اختيار الأوضة، والكاميرا بعدها على طول).
  List<JourneyStop> get stops => simple
      // «أخرى»: صور، وبعدها ملاحظاتك، وبعدها المراجعة (زرار الإرسال).
      ? const <JourneyStop>[
          JourneyStop(
            key: designKey,
            label: 'الصور',
            phase: JourneyPhase.room,
            roomIndex: 0,
            roomStep: 1,
          ),
          JourneyStop(
            key: roomNotesKey,
            label: 'ملاحظاتك',
            phase: JourneyPhase.room,
            roomIndex: 0,
            roomStep: 2,
          ),
          JourneyStop(
            key: reviewKey,
            label: 'المراجعة',
            phase: JourneyPhase.project,
          ),
        ]
      : <JourneyStop>[
          JourneyStop(
            key: roomsKey,
            label: 'اختيار الأوضة',
            phase: JourneyPhase.roomPick,
          ),
          for (var r = 0; r < rooms; r++) ...roomStops(r),
          ...projectStops,
        ];

  /// الشريط اللي بيتعرض تحت الهيدر: اسم لكل خطوة في الطلب كله.
  /// الأسماء دي للهيدر (عنوان الخطوة اللي أنت فيها) — مش للرسم.
  OrderSteps get bar => OrderSteps(<String>[
        for (final stop in stops) stop.label,
      ]);

  /// سطر الهيدر: «الخطوة التانية من تسعة · ملاحظات الصور».
  /// الرقم والعدد من نفس القايمة اللي الشريط بيرسمها، فالعميل بيقرا
  /// نفس الرقم اللي شايفه تحت الهيدر من أول شاشة لآخرها.
  String subtitleAt(int step) => bar.subtitle(step);

  /// الشريط المرسوم: نفس قايمة الخطوات بالظبط — مفيش قايمة تانية للرسم.
  /// (كان في قايمة مختصرة «أوضة ١ + الأولويات + المراجعة» فالشاشة كانت
  /// بتقول «من تلاتة» وبعدها «من تسعة» في نفس الرحلة.)
  OrderSteps get segments => bar;

  /// رقم القطعة المرسومة (يبدأ من ١) للخطوة رقم [step] (برضه من ١).
  int segmentOf(int step) => bar.clampStep(step);

  /// رقم الخطوة (يبدأ من ١) لمفتاح وشاشة أوضة معينة.
  /// مش لاقي الخطوة؟ بنرجع آخر خطوة بدل رقم غلط على الشاشة.
  int stepOf(String key, {int room = 0}) {
    assert(allKeys.contains(key), 'journey step key غير معروف: $key');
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

/// تقدّم الرحلة: لكل خطوة من خطوات الشريط، هل فيها محتوى فعلًا؟
///
/// العدّاد بيعد **نفس** الخطوات اللي الشريط بيرسمها، والخطوة بتتحسب جاهزة
/// بس لما يكون فيها حاجة — مش لأنها عدّت. «المراجعة» مبتتحسبش جاهزة غير
/// بعد الإرسال، فالطلب قبل الإرسال أقصى حاجة فيه «٨ من ٩».
({int done, int total}) journeyProgress(JourneyState state, JourneyPlan plan) {
  final stops = plan.stops;
  var done = 0;
  for (final stop in stops) {
    if (_stopDone(state, stop)) done++;
  }
  return (done: done, total: stops.length);
}

bool _stopDone(JourneyState state, JourneyStop stop) {
  final i = stop.roomIndex ?? 0;
  final room = state.room(i);
  switch (stop.key) {
    case JourneyPlan.roomsKey:
      return room.roomKey.isNotEmpty && room.categoryId.isNotEmpty;
    case JourneyPlan.designKey:
      return room.photoIds.isNotEmpty || state.photosOf(i).isNotEmpty;
    case JourneyPlan.photoNotesKey:
      return state
          .photosOf(i)
          .any((p) => (p.note ?? '').trim().isNotEmpty);
    case JourneyPlan.placeKey:
      return room.placeReady.isNotEmpty && room.placePhotoId != null;
    case JourneyPlan.questionsKey:
      return room.needs.isNotEmpty ||
          room.style != null ||
          room.level != null ||
          room.doors != null ||
          room.kitchen != null ||
          room.chairs != null;
    case JourneyPlan.sizeKey:
      return room.fields.values.any((v) => v is Map && v['value_cm'] != null);
    case JourneyPlan.roomNotesKey:
      return room.notes.trim().isNotEmpty;
    case JourneyPlan.budgetKey:
      return state.project.priorities.isNotEmpty &&
          state.project.budgetBand != 'undecided';
    case JourneyPlan.reviewKey:
      // المراجعة جاهزة لما الطلب يتبعت — قبل كده لسه خطوة.
      return false;
    default:
      return false;
  }
}

/// خطة الرحلة للطلب ده، مقروءة من الطلب المحفوظ (وضع + عدد أوض).
final journeyPlanProvider = FutureProvider.family<JourneyPlan, String>(
  (ref, requestId) async {
    final request = await ref.watch(roomRequestProvider(requestId).future);
    final rooms = roomsOf(request).length;
    return JourneyPlan(
      roomCount: rooms < 1 ? 1 : rooms,
      simple: isSimpleRequest(request),
    );
  },
);

/// «أخرى»: طلب من أوضة واحدة اسمها «أخرى» → المسار القصير.
/// دالة صافية على الطلب المحفوظ، فبتتختبر.
bool isSimpleRequest(Map<String, dynamic>? request) {
  final rooms = roomsOf(request);
  if (rooms.length != 1) return false;
  final name = rooms.first['name_ar'];
  return name is String && JourneyPlan.isSimpleSection(name);
}

/// خطة الرحلة للعرض في شاشة: من الطلب المحفوظ لو اتقرا، وإلا من الذاكرة.
/// بتتحط في build عشان rebuild يتبع تغيّر الطلب أو الذاكرة.
JourneyPlan journeyPlanOf(WidgetRef ref, String? requestId) {
  if (requestId != null && requestId.isNotEmpty && requestId != 'new') {
    final plan = ref.watch(journeyPlanProvider(requestId)).valueOrNull;
    if (plan != null) return plan;
  }
  final state = ref.watch(fullFurnishingProvider);
  final picked = state.picked;
  return JourneyPlan(
    roomCount: picked.isEmpty ? 1 : picked.length,
    simple: picked.length == 1 &&
        JourneyPlan.isSimpleSection(picked.first.nameAr),
  );
}

/// نفس الخطة من غير ما نستنى الطلب — للشاشات اللي مش خطوة في الرحلة
/// (زي متابعة الطلب أو مشاركة الطلب) واللي الشريط فيها مخفي أصلاً.
const JourneyPlan emptyJourneyPlan = JourneyPlan(roomCount: 1);

/// أول خطوة ناقصة في الطلب — المكان اللي العميل بيرجعله لو قفل التطبيق
/// أو فتح المسودة من «طلباتي». دالة صافية على الطلب المحفوظ، فبتتختبر.
String resumeLeafFor(Map<String, dynamic> request) {
  final rooms = roomsOf(request);
  // مفيش أوض لسه: الرجوع لاختيار الأوض، وهو أول خطوة في الوضعين.
  if (rooms.isEmpty) return 'rooms';
  // «أخرى»: مفيش مكان ولا أسئلة ولا مقاسات — صور، وبعدها ملاحظات، وبعدها
  // المراجعة. الرجوع بيمشي على نفس المسار القصير.
  if (isSimpleRequest(request)) {
    final room = rooms.first;
    final photos = (room['photo_ids'] as List?) ?? const <dynamic>[];
    if (photos.isEmpty) return 'room/0/camera';
    final notes = (room['notes'] as String?)?.trim() ?? '';
    if (notes.isEmpty) return 'room/0/notes';
    return 'review';
  }
  for (var i = 0; i < rooms.length; i++) {
    final room = rooms[i];
    // الصور أول خطوة في الأوضة: أوضة من غير صور ترجع للكاميرا.
    final photos = (room['photo_ids'] as List?) ?? const <dynamic>[];
    if (photos.isEmpty) return 'room/$i/camera';
    // بعد الصور: ملاحظات الصور (مالهاش أثر على الأوضة نفسها)، وبعدها المكان.
    final place = (room['place_photo_id'] as String?)?.trim() ?? '';
    // شاشة الأسئلة هي اللي بتكتب style و level و needs.
    final needs = (room['needs'] as List?) ?? const <dynamic>[];
    final answered = needs.isNotEmpty ||
        room['style'] != null ||
        room['level'] != null ||
        room['doors'] != null ||
        room['kitchen'] != null ||
        room['chairs'] != null;
    if (!answered && place.isEmpty) return 'room/$i/place';
    if (!answered) return 'room/$i/questions';
    // شاشة المقاسات هي اللي بتكتب fields.
    final fields = room['fields'];
    final sized = fields is Map && fields.isNotEmpty;
    if (!sized) return 'room/$i/size';
    // آخر خطوة في الأوضة: ملاحظات الأوضة.
    final notes = (room['notes'] as String?)?.trim() ?? '';
    if (notes.isEmpty) return 'room/$i/notes';
  }
  final priorities = request['priorities'];
  final hasPriorities = priorities is List && priorities.isNotEmpty;
  final band = request['budget_band'];
  if (!hasPriorities && (band == null || band == 'undecided')) return 'budget';
  return 'review';
}

/// نفس الحاجة، بس مسار كامل جاهز للـ push.
String resumeRouteFor(Map<String, dynamic> request) {
  final id = request['id'];
  return '/request/$id/${resumeLeafFor(request)}';
}
