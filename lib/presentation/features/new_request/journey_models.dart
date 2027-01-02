// موديلات رحلة الطلب: حالة الحفظ، مسودة الأوضة، مسودة المشروع،
// وحالة الرحلة كلها. بيانات نقية — المنطق في journey_controller.dart.
import '../../../data/models.dart';
import 'room_journey.dart' show PickedRoom;

/// حالة الحفظ اللي الشاشات بتعرضها في الهيدر.
enum JourneySave { idle, pending, saving, saved, failed }
// ---------------------------------------------------------------------------
// أوضة واحدة بكل اللي بيتكتب فيها.
// ---------------------------------------------------------------------------

class RoomDraft {
  const RoomDraft({
    required this.roomKey,
    required this.categoryId,
    required this.nameAr,
    this.placeReady = '',
    this.placePhotoId,
    this.photoIds = const <String>[],
    this.needs = const <String>[],
    this.style,
    this.level,
    this.doors,
    this.kitchen,
    this.chairs,
    this.fields = const <String, dynamic>{},
    this.notes = '',
    this.answers = const <String, List<String>>{},
  });

  final String roomKey;
  final String categoryId;
  final String nameAr;
  final String placeReady;
  final String? placePhotoId;
  final List<String> photoIds;
  final List<String> needs;
  final String? style;
  final String? level;
  final String? doors;
  final Map<String, dynamic>? kitchen;
  final String? chairs;
  final Map<String, dynamic> fields;
  final String notes;

  /// إجابات الأسئلة الجديدة بمفاتيح الكتالوج: `room.work_type` → الاختيارات
  /// المختارة. الأسئلة القديمة (الطراز/فئة الخامة/الاحتياجات/الأجهزة)
  /// ليها حقولها فوق، والسيرفر بيحوّلها لمفاتيح الكتالوج وقت الحفظ.
  final Map<String, List<String>> answers;

  /// الاختيارات المختارة لسؤال، أو لستة فاضية.
  List<String> answer(String key) => answers[key] ?? const <String>[];

  /// هل اتجاوب أي سؤال من أسئلة خطوة «الطراز والخامات»؟
  bool get hasFinishAnswers =>
      style != null ||
      level != null ||
      doors != null ||
      <String>[
        'room.work_type',
        'room.finish_look',
        'room.gloss',
        'room.top_cabinets',
        'room.countertop',
      ].any((key) => answer(key).isNotEmpty);

  factory RoomDraft.fromPicked(PickedRoom room) => RoomDraft(
        roomKey: room.roomKey,
        categoryId: room.categoryId,
        nameAr: room.nameAr,
      );

  /// من صف محفوظ في `requests.rooms` — نفس المفاتيح اللي بنكتبها.
  factory RoomDraft.fromJson(Map<String, dynamic> row) {
    String text(Object? v) => v is String ? v : '';
    String? opt(Object? v) {
      final s = text(v).trim();
      return s.isEmpty ? null : s;
    }

    List<String> strings(Object? v) => <String>[
          if (v is List)
            for (final e in v)
              if (e is String && e.isNotEmpty) e,
        ];

    final fields = row['fields'];
    final kitchen = row['kitchen'];
    return RoomDraft(
      roomKey: text(row['room_key']),
      categoryId: text(row['category_id']),
      nameAr: text(row['name_ar']),
      placeReady: text(row['place_ready']),
      placePhotoId: opt(row['place_photo_id']),
      photoIds: strings(row['photo_ids']),
      needs: strings(row['needs']),
      style: opt(row['style']),
      level: opt(row['level']),
      doors: opt(row['doors']),
      kitchen: kitchen is Map
          ? Map<String, dynamic>.from(kitchen)
          : null,
      chairs: opt(row['chairs']),
      fields: fields is Map ? Map<String, dynamic>.from(fields) : const {},
      notes: text(row['notes']),
      answers: _answersFromJson(row['answers']),
    );
  }

  /// نفس شكل الحمولة اللي `save_journey_rooms` بتقراه.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'room_key': roomKey,
        'category_id': categoryId,
        'name_ar': nameAr,
        'notes': notes,
        'fields': fields,
        'needs': needs,
        'photo_ids': photoIds,
        if (placeReady.isNotEmpty) 'place_ready': placeReady,
        if (placePhotoId != null) 'place_photo_id': placePhotoId,
        if (style != null) 'style': style,
        if (level != null) 'level': level,
        if (doors != null) 'doors': doors,
        if (kitchen != null) 'kitchen': kitchen,
        if (chairs != null) 'chairs': chairs,
        if (answers.isNotEmpty) 'answers': answers,
      };

  RoomDraft copyWith({
    String? roomKey,
    String? categoryId,
    String? nameAr,
    String? placeReady,
    String? placePhotoId,
    bool clearPlacePhoto = false,
    List<String>? photoIds,
    List<String>? needs,
    String? style,
    String? level,
    String? doors,
    Map<String, dynamic>? kitchen,
    String? chairs,
    Map<String, dynamic>? fields,
    String? notes,
    Map<String, List<String>>? answers,
  }) =>
      RoomDraft(
        roomKey: roomKey ?? this.roomKey,
        categoryId: categoryId ?? this.categoryId,
        nameAr: nameAr ?? this.nameAr,
        placeReady: placeReady ?? this.placeReady,
        placePhotoId:
            clearPlacePhoto ? placePhotoId : (placePhotoId ?? this.placePhotoId),
        photoIds: photoIds ?? this.photoIds,
        needs: needs ?? this.needs,
        style: style ?? this.style,
        level: level ?? this.level,
        doors: doors ?? this.doors,
        kitchen: kitchen ?? this.kitchen,
        chairs: chairs ?? this.chairs,
        fields: fields ?? this.fields,
        notes: notes ?? this.notes,
        answers: answers ?? this.answers,
      );
}

/// إجابات الأسئلة الجديدة من الحمولة المحفوظة: مفتاح الكتالوج → الاختيارات.
Map<String, List<String>> _answersFromJson(Object? raw) {
  if (raw is! Map) return const <String, List<String>>{};
  final out = <String, List<String>>{};
  for (final entry in raw.entries) {
    final key = entry.key;
    final value = entry.value;
    if (key is! String || key.isEmpty || value is! List) continue;
    final picked = <String>[
      for (final v in value)
        if (v is String && v.isNotEmpty) v,
    ];
    if (picked.isNotEmpty) out[key] = picked;
  }
  return out;
}

/// الأولويات والميزانية: على الطلب، مش على أوضة.
class ProjectDraft {
  const ProjectDraft({
    this.priorities = const <String>[],
    this.budgetBand = 'undecided',
    this.budgetMin,
    this.budgetMax,
    this.finishTime,
  });

  final List<String> priorities;
  final String budgetBand;
  final int? budgetMin;
  final int? budgetMax;

  /// «محتاج الشغل إمتى؟» — مفتاح من كتالوج الأسئلة (order.finish_time)،
  /// أو null لو العميل لسه ما اختارش.
  final String? finishTime;

  factory ProjectDraft.fromRequest(Map<String, dynamic>? request) {
    int? num_(Object? v) => v is num ? v.toInt() : null;
    final band = request?['budget_band'];
    final priorities = request?['priorities'];
    return ProjectDraft(
      priorities: <String>[
        if (priorities is List)
          for (final p in priorities)
            if (p is String) p,
      ],
      budgetBand: band is String && band.isNotEmpty ? band : 'undecided',
      budgetMin: num_(request?['budget_min']),
      budgetMax: num_(request?['budget_max']),
      finishTime: switch (request?['finish_time']) {
        final String v when v.trim().isNotEmpty => v.trim(),
        _ => null,
      },
    );
  }

  /// [clearBudgetRange] بيسمح بمسح «من / إلى»: الشاشة بتبعت القيمة
  /// الفاضية null لما العميل يمسح الخانة، ومن غير العلم ده copyWith كان
  /// بيرجّع القيمة القديمة فالمبلغ القديم بيفضل محفوظ على الطلب.
  ProjectDraft copyWith({
    List<String>? priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
    bool clearFinishTime = false,
    bool clearBudgetRange = false,
  }) =>
      ProjectDraft(
        priorities: priorities ?? this.priorities,
        budgetBand: budgetBand ?? this.budgetBand,
        budgetMin:
            clearBudgetRange ? budgetMin : (budgetMin ?? this.budgetMin),
        budgetMax:
            clearBudgetRange ? budgetMax : (budgetMax ?? this.budgetMax),
        finishTime:
            clearFinishTime ? finishTime : (finishTime ?? this.finishTime),
      );
}

// ---------------------------------------------------------------------------
// حالة الطلب كاملة.
// ---------------------------------------------------------------------------

class JourneyState {
  const JourneyState({
    required this.requestId,
    this.rooms = const <RoomDraft>[],
    this.project = const ProjectDraft(),
    this.photos = const <RequestPhoto>[],
    this.categoryId = '',
    this.save = JourneySave.idle,
    this.error,
    this.errorEn,
    this.loaded = false,
    this.readFailed = false,
    this.preparing = false,
  });

  final String requestId;
  final List<RoomDraft> rooms;
  final ProjectDraft project;
  final List<RequestPhoto> photos;
  final String categoryId;
  final JourneySave save;
  final String? error;

  /// نفس رسالة الخطأ بالإنجليزي. لو مش موجودة بنعرض العربي.
  final String? errorEn;

  /// رسالة الخطأ بلغة الشاشة.
  String? errorFor({required bool isArabic}) =>
      isArabic ? error : (errorEn ?? error);

  final bool loaded;

  /// القراءة من السيرفر فشلت (مش الأوض ناقصة): الشاشة بتقول السبب الحقيقي
  /// بدل «الأوضة مش موجودة، ابدأ من اختيار الأوضة»، و«جرّب تاني» بيقرا تاني
  /// فعلًا بدل ما يقرا الحالة اللي فشلت.
  final bool readFailed;

  /// الخطوة الجاية بتتجهّز: الشاشة الحالية بتفضل مكانها والشريط شغال،
  /// ومابننتقلش غير لما تكون جاهزة.
  final bool preparing;

  /// أوضة بالرقم. الفهرس برّه المدى بيرجع أوضة فاضية بدل ما يرمي.
  RoomDraft room(int index) => index >= 0 && index < rooms.length
      ? rooms[index]
      : const RoomDraft(roomKey: '', categoryId: '', nameAr: '');

  List<RequestPhoto> photosOf(int roomIndex) => <RequestPhoto>[
        for (final p in photos)
          if (p.roomIndex == roomIndex && p.kind != 'place') p,
      ];

  JourneyState copyWith({
    List<RoomDraft>? rooms,
    ProjectDraft? project,
    List<RequestPhoto>? photos,
    String? categoryId,
    JourneySave? save,
    String? error,
    String? errorEn,
    bool? loaded,
    bool? readFailed,
    bool? preparing,
    bool clearError = false,
  }) =>
      JourneyState(
        requestId: requestId,
        rooms: rooms ?? this.rooms,
        project: project ?? this.project,
        photos: photos ?? this.photos,
        categoryId: categoryId ?? this.categoryId,
        save: save ?? this.save,
        error: clearError ? null : (error ?? this.error),
        errorEn: clearError ? null : (errorEn ?? this.errorEn),
        loaded: loaded ?? this.loaded,
        readFailed: readFailed ?? this.readFailed,
        preparing: preparing ?? this.preparing,
      );
}

