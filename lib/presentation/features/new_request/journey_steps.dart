// مصدر واحد لكل خطوات الرحلة.
//
// كل شاشة بتسأل نفس السؤال: «أنا فين في الطلب ده؟»، ومحدش بيحسب الشريط
// أو ترتيب الخطوات بنفسه. الترتيب والأسماء والعدد كله هنا وبس.
//
// الرحلة واحدة لكل طلب، وعددها ٩ خطوات:
//   ١ نوع الطلب · ٢ صور ومكان · ٣ ملاحظات الصور · ٤ الطراز والخامات
//   ٥ الاستخدام والأجهزة · ٦ المقاسات · ٧ الأولويات والميزانية
//   ٨ ملاحظات الأوضة وميعاد الشغل · ٩ المراجعة
import 'room_journey.dart';
import 'journey_controller.dart';
import 'order_steps.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';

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

  /// مفتاح ثابت للخطوة. مش نفس اسم الراوت: شاشة صور المكان (camera)
  /// وشاشة ملاحظات الصور (photo-notes) ليهم نفس آخر قطعة في المسار،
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

  /// اسم الخطوة باللغة اللي العميل شايفها. [label] بيفضل عربي لأنه كمان
  /// المفتاح اللي الشاشات والاختبارات بتقارن بيه.
  String labelFor(AppLocalizations l10n) => switch (key) {
        JourneyPlan.roomsKey => l10n.stepChooseType,
        JourneyPlan.photosPlaceKey => l10n.stepPhotosAndPlace,
        JourneyPlan.photoNotesKey => l10n.stepPhotoNotes,
        JourneyPlan.finishKey => l10n.stepFinishMaterials,
        JourneyPlan.usageKey => l10n.stepQuestionUsage,
        JourneyPlan.sizeKey => l10n.stepSizes,
        JourneyPlan.budgetKey => l10n.stepPrioritiesBudget,
        JourneyPlan.roomNotesKey => l10n.stepNotesAndTiming,
        JourneyPlan.reviewKey => l10n.stepReview,
        _ => label,
      };
}

/// الرحلة كلها: ٩ خطوات، واحدة لكل طلب ومهما كان القسم.
///
/// مفيش «وضع» تاني ومفيش عدد أوض: اختيار النوع، صور ومكان، ملاحظات الصور،
/// أسئلة الطراز والخامات، أسئلة الاستخدام والأجهزة، المقاسات، الأولويات
/// والميزانية، ملاحظات الأوضة وميعاد الشغل، المراجعة. العدد ثابت في الكود،
/// فمستحيل شاشتين يقولوا رقمين.
class JourneyPlan {
  const JourneyPlan();

  // مفاتيح الخطوات، الشاشات بتسأل بيها، مش بأسماء الراوت.
  static const String roomsKey = 'rooms';
  static const String photosPlaceKey = 'photos-place';
  static const String photoNotesKey = 'photo-notes';
  static const String finishKey = 'finish';
  static const String usageKey = 'usage';
  static const String sizeKey = 'size';
  static const String budgetKey = 'budget';
  static const String roomNotesKey = 'room-notes';
  static const String reviewKey = 'review';

  /// أسماء خطوات الأوضة الستة، بالترتيب: صور ومكان ← ملاحظات الصور ←
  /// الطراز والخامات ← الاستخدام والأجهزة ← المقاسات ← الملاحظات.
  /// الترتيب ده متغطي باختبارات `test/journey/journey_plan_test.dart` —
  /// أي تغيير فيه يكسرها.
  static const List<String> roomStepLabels = <String>[
    'الصور والمكان',
    'ملاحظات الصور',
    'الطراز والخامات',
    'الاستخدام والأجهزة',
    'المقاسات',
    'الملاحظات',
  ];

  /// مفاتيح خطوات الأوضة الستة، بنفس الترتيب.
  static const List<String> roomStepKeys = <String>[
    photosPlaceKey,
    photoNotesKey,
    finishKey,
    usageKey,
    sizeKey,
    roomNotesKey,
  ];

  /// كل مفاتيح الخطوات المعروفة. أي مفتاح براها غلط وبيبان في وضع
  /// الـdebug بدل ما يعدّي بصمت.
  static const List<String> allKeys = <String>[
    roomsKey,
    photosPlaceKey,
    photoNotesKey,
    finishKey,
    usageKey,
    sizeKey,
    budgetKey,
    roomNotesKey,
    reviewKey,
  ];

  /// خطوات الأوضة: الصور والمكان، ملاحظات الصور، الطراز والخامات،
  /// الاستخدام والأجهزة، المقاسات، الملاحظات.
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

  /// الخطوة اللي على مستوى الطلب كله قبل آخر خطوة أوضة: الأولويات
  /// والميزانية. بتتسأل مرة واحدة بعد المقاسات.
  static const JourneyStop budgetStop = JourneyStop(
    key: budgetKey,
    label: 'الأولويات والميزانية',
    phase: JourneyPhase.project,
  );

  /// المراجعة: آخر خطوة في الرحلة.
  static const JourneyStop reviewStop = JourneyStop(
    key: reviewKey,
    label: 'المراجعة',
    phase: JourneyPhase.project,
  );

  /// الخطوات كاملة، بالترتيب: اختيار النوع، وبعدها خطوات الأوضة الستة
  /// ما عدا الملاحظات، وبعدهم الأولويات والميزانية، وبعدها الملاحظات
  /// (وميعاد الشغل معاها)، وبعدها المراجعة. ٩ خطوات في كل طلب.
  static final List<JourneyStop> stops = <JourneyStop>[
    const JourneyStop(
      key: roomsKey,
      label: 'اختيار النوع',
      phase: JourneyPhase.roomPick,
    ),
    for (final stop in roomStops(0))
      if (stop.key != roomNotesKey) stop,
    budgetStop,
    for (final stop in roomStops(0))
      if (stop.key == roomNotesKey) stop,
    reviewStop,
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

  /// نفس سطر الهيدر باللغة اللي العميل شايفها.
  String subtitleAtFor(AppLocalizations l10n, int step) =>
      barFor(l10n).subtitleFor(l10n, step);

  /// الشريط بأسماء الخطوات في لغة العميل.
  OrderSteps barFor(AppLocalizations l10n) => OrderSteps(<String>[
        for (final stop in stops) stop.labelFor(l10n),
      ]);

  /// الشريط المرسوم: نفس قايمة الخطوات بالظبط — مفيش قايمة تانية للرسم.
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
  final stops = JourneyPlan.stops;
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
    case JourneyPlan.photosPlaceKey:
      return (room.photoIds.isNotEmpty || state.photosOf(i).isNotEmpty) &&
          room.placeReady.isNotEmpty;
    case JourneyPlan.photoNotesKey:
      return state
          .photosOf(i)
          .any((p) => (p.note ?? '').trim().isNotEmpty);
    case JourneyPlan.finishKey:
      return room.hasFinishAnswers;
    case JourneyPlan.usageKey:
      return room.needs.isNotEmpty ||
          room.chairs != null ||
          room.kitchen != null ||
          room.answer('room.appliances_exist').isNotEmpty;
    case JourneyPlan.sizeKey:
      return room.fields.values.any((v) => v is Map && v['value_cm'] != null);
    case JourneyPlan.budgetKey:
      return state.project.priorities.isNotEmpty &&
          state.project.budgetBand != 'undecided';
    case JourneyPlan.roomNotesKey:
      return room.notes.trim().isNotEmpty || state.project.finishTime != null;
    case JourneyPlan.reviewKey:
      // المراجعة جاهزة لما الطلب يتبعت — قبل كده لسه خطوة.
      return false;
    default:
      return false;
  }
}

/// عرض عمود الرحلة على التابلت: المحتوى بيتوسّط بدل ما يتفرّد على الشاشة
/// كلها. الرقم واحد لكل شاشات الرحلة، والشاشات اللي برّاها مش بتستخدمه.
const double kJourneyContentMaxWidth = AppSize.flowContentMaxWidth;

/// مساحة زيادة في آخر المحتوى: ارتفاع الزرار الثابت وهامشه، عشان آخر صف
/// يبان كامل وتحته هوا لما السكرول يوصل لآخره.
const double kJourneyFooterInset = AppSize.flowFooterInset;

/// ارتفاع صف الاختيار الموحّد في كل شاشات الرحلة.
const double kJourneyRowHeight = AppSize.choiceRow;

/// المسافة بين صفوف الاختيار: من سلّم المسافات.
const double kJourneyRowGap = AppSpace.s8;

/// خطة الرحلة: واحدة لكل طلب. الشاشات بتقرا منها ومفيش حساب في أي مكان.
const JourneyPlan journeyPlan = JourneyPlan();

/// أول خطوة ناقصة في الطلب — المكان اللي العميل بيرجعله لو قفل التطبيق
/// أو فتح المسودة من «طلباتي». دالة صافية على الطلب المحفوظ، فبتتختبر.
String resumeLeafFor(Map<String, dynamic> request) {
  final rooms = roomsOf(request);
  // مفيش أوض لسه: الرجوع لاختيار الأوض، وهو أول خطوة في الوضعين.
  if (rooms.isEmpty) return 'rooms';
  // أوضة واحدة بس في الرحلة: الرجوع دايماً على أوضة ٠.
  const i = 0;
  final room = rooms.first;
  // الصور والمكان أول خطوة في الأوضة: أوضة من غير صور ترجع للكاميرا.
  final photos = (room['photo_ids'] as List?) ?? const <dynamic>[];
  final place = (room['place_photo_id'] as String?)?.trim() ?? '';
  final ready = (room['place_ready'] as String?)?.trim() ?? '';
  if (photos.isEmpty) return 'room/$i/camera';
  // جاهزية المكان بتتسأل في نفس الصفحة، فمن غيرها بنرجع لنفس الخطوة.
  if (ready.isEmpty && place.isEmpty) return 'room/$i/camera';
  // أسئلة الطراز والخامات: أول سؤال فيها هو الطراز.
  final answers = room['answers'];
  final answered = <String>{
    if (answers is Map)
      for (final e in answers.entries)
        if (e.value is List && (e.value as List).isNotEmpty) e.key as String,
    if (room['style'] != null) 'room.style',
    if (room['level'] != null) 'room.level',
    if (room['doors'] != null) 'room.doors',
  };
  if (!answered.any(_finishKeys.contains)) return 'room/$i/finish';
  final needs = (room['needs'] as List?) ?? const <dynamic>[];
  final usage = needs.isNotEmpty ||
      room['chairs'] != null ||
      room['kitchen'] != null ||
      answered.contains('room.appliances_exist');
  if (!usage) return 'room/$i/usage';
  // شاشة المقاسات هي اللي بتكتب fields.
  final fields = room['fields'];
  final sized = fields is Map && fields.isNotEmpty;
  if (!sized) return 'room/$i/size';
  final priorities = request['priorities'];
  final hasPriorities = priorities is List && priorities.isNotEmpty;
  final band = request['budget_band'];
  if (!hasPriorities && (band == null || band == 'undecided')) return 'budget';
  // آخر خطوة في الأوضة: الملاحظات وميعاد الشغل.
  final notes = (room['notes'] as String?)?.trim() ?? '';
  final finishTime = (request['finish_time'] as String?)?.trim() ?? '';
  if (notes.isEmpty && finishTime.isEmpty) return 'room/$i/notes';
  return 'review';
}

/// أسئلة خطوة «الطراز والخامات» — أي واحدة اتجاوبت بتخلي الخطوة جاهزة.
const Set<String> _finishKeys = <String>{
  'room.style',
  'room.level',
  'room.work_type',
  'room.finish_look',
  'room.gloss',
  'room.top_cabinets',
  'room.countertop',
  'room.doors',
};

/// نفس الحاجة، بس مسار كامل جاهز للـ push.
String resumeRouteFor(Map<String, dynamic> request) {
  final id = request['id'];
  return '/request/$id/${resumeLeafFor(request)}';
}
