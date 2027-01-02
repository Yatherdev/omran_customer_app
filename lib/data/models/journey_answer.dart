/// إجابات الرحلة زي ما `get_request_answers` بترجعها: سؤال واحد في كل صف،
/// ومعه اختياراته كلها واللي العميل اختاره معلَّم.
///
/// الصف بيوصف السؤال نفسه (مفتاحه، نوعه، اسمه عربي/إنجليزي) + مكانه (طلب
/// ولا أوضة) + الإجابة. الاختيارات بترجع كاملة عشان شاشة الورشة وورقة الطلب
/// يعرضوا نفس الحاجة: كل الاختيارات، والمختار منها معلَّم — مش المختار بس.
library;

import '../../core/json_num.dart';

/// اختيار واحد جوه سؤال.
class JourneyAnswerOption {
  const JourneyAnswerOption({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.chosen,
  });

  /// مفتاح ثابت (إنجليزي) — هو اللي بيتخزن في `option_keys`.
  final String key;
  final String labelAr;
  final String labelEn;

  /// العميل اختاره ولا لأ.
  final bool chosen;

  factory JourneyAnswerOption.fromJson(Map<String, dynamic> j) =>
      JourneyAnswerOption(
        key: (j['key'] ?? '').toString(),
        labelAr: (j['label_ar'] ?? '').toString(),
        labelEn: (j['label_en'] ?? '').toString(),
        chosen: j['chosen'] == true,
      );

  /// الاسم باللغة اللي العميل شايفها.
  String label(bool isArabic) {
    final ar = labelAr.trim();
    if (isArabic) return ar.isEmpty ? labelEn : ar;
    final en = labelEn.trim();
    return en.isEmpty ? ar : en;
  }
}

/// إجابة سؤال واحد.
class JourneyAnswer {
  const JourneyAnswer({
    required this.questionKey,
    required this.scope,
    required this.type,
    required this.labelAr,
    required this.labelEn,
    required this.options,
    required this.optionKeys,
    this.roomId,
    this.roomKey,
    this.roomNameAr,
    this.valueNumber,
    this.valueText,
    this.source = '',
    this.sort = 0,
  });

  /// مفتاح السؤال الثابت، زي `room.style` أو `order.priorities`.
  final String questionKey;

  /// order | room
  final String scope;

  /// single | multiple | number | measurement
  final String type;

  final String labelAr;
  final String labelEn;

  /// مكان السؤال: فاضي في أسئلة الطلب كله.
  final String? roomId;
  final String? roomKey;
  final String? roomNameAr;

  /// كل اختيارات السؤال، والمختار منها معلَّم.
  final List<JourneyAnswerOption> options;

  /// مفاتيح اللي اتختار — أسرع للمقارنة من لفة على [options].
  final List<String> optionKeys;

  final num? valueNumber;
  final String? valueText;

  /// journey | legacy | staff
  final String source;

  final int sort;

  bool get isOrderLevel => scope == 'order';
  bool get isMultiple => type == 'multiple';
  bool get isNumeric => type == 'number' || type == 'measurement';

  /// اللي اتختار بالترتيب اللي في السؤال.
  List<JourneyAnswerOption> get chosen =>
      [for (final o in options) if (o.chosen) o];

  /// اتجاوب ولا لسه؟ الرقم مش صفر، والاختيار فيه حاجة مختارة.
  bool get answered =>
      optionKeys.isNotEmpty || valueNumber != null || (valueText ?? '').isNotEmpty;

  String label(bool isArabic) {
    final ar = labelAr.trim();
    if (isArabic) return ar.isEmpty ? labelEn : ar;
    final en = labelEn.trim();
    return en.isEmpty ? ar : en;
  }

  factory JourneyAnswer.fromJson(Map<String, dynamic> j) {
    final rawOptions = j['options'];
    final options = <JourneyAnswerOption>[
      if (rawOptions is List)
        for (final o in rawOptions)
          if (o is Map)
            JourneyAnswerOption.fromJson(Map<String, dynamic>.from(o)),
    ];
    final rawKeys = j['option_keys'];
    return JourneyAnswer(
      questionKey: (j['question_key'] ?? '').toString(),
      scope: (j['scope'] ?? '').toString(),
      type: (j['type'] ?? '').toString(),
      labelAr: (j['label_ar'] ?? '').toString(),
      labelEn: (j['label_en'] ?? '').toString(),
      roomId: j['room_id'] as String?,
      roomKey: j['room_key'] as String?,
      roomNameAr: j['room_name_ar'] as String?,
      options: options,
      optionKeys: <String>[
        if (rawKeys is List)
          for (final k in rawKeys)
            if (k != null) k.toString(),
      ],
      valueNumber: asNum(j['value_number']),
      valueText: j['value_text'] as String?,
      source: (j['source'] ?? '').toString(),
      sort: asInt(j['sort'], 0),
    );
  }
}

/// كل إجابات طلب واحد: أسئلة الطلب كله، وكل أوضة بأسئلتها.
class JourneyAnswerSheet {
  const JourneyAnswerSheet({required this.orderAnswers, required this.rooms});

  final List<JourneyAnswer> orderAnswers;
  final List<JourneyRoomAnswers> rooms;

  bool get isEmpty => orderAnswers.isEmpty && rooms.isEmpty;

  /// أي سؤال لسه من غير إجابة — شاشة الورشة بتعرضه «من غير إجابة».
  int get unanswered =>
      orderAnswers.where((a) => !a.answered).length +
      rooms.fold<int>(0, (sum, r) => sum + r.answers.where((a) => !a.answered).length);

  factory JourneyAnswerSheet.fromRows(List<Map<String, dynamic>> rows) {
    final answers = [for (final r in rows) JourneyAnswer.fromJson(r)]
      ..sort((a, b) => a.sort.compareTo(b.sort));
    final order = <JourneyAnswer>[
      for (final a in answers)
        if (a.isOrderLevel) a,
    ];
    // الأوض بترتيب ظهورها في النتيجة (الـRPC بترجعها مرتّبة بـ sort الأوضة).
    final byRoom = <String, List<JourneyAnswer>>{};
    final roomNames = <String, String?>{};
    for (final a in answers) {
      if (a.isOrderLevel) continue;
      final id = a.roomId ?? '';
      byRoom.putIfAbsent(id, () => <JourneyAnswer>[]).add(a);
      roomNames[id] = a.roomNameAr;
    }
    return JourneyAnswerSheet(
      orderAnswers: order,
      rooms: <JourneyRoomAnswers>[
        for (final e in byRoom.entries)
          JourneyRoomAnswers(
            roomId: e.key,
            roomNameAr: roomNames[e.key],
            answers: e.value,
          ),
      ],
    );
  }
}

/// أسئلة أوضة واحدة.
class JourneyRoomAnswers {
  const JourneyRoomAnswers({
    required this.roomId,
    required this.roomNameAr,
    required this.answers,
  });

  final String roomId;
  final String? roomNameAr;
  final List<JourneyAnswer> answers;

  JourneyAnswer? byKey(String key) {
    for (final a in answers) {
      if (a.questionKey == key) return a;
    }
    return null;
  }
}
