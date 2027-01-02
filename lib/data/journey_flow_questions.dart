// أسئلة الرحلة الجديدة: المفاتيح والاختيارات اللي بتتبعت للسيرفر.
//
// المفاتيح دي هي نفسها مفاتيح كتالوج الأسئلة في الداتابيز
// (`journey_question_defs`)، والاختيارات هي نفس مفاتيح اختياراتها.
// `test/data/journey_flow_questions_test.dart` بيقارن الملف ده بالميجريشن،
// فأي اختيار بيتغير في ناحية لازم يتغير في التانية وإلا الاختبار بيقع.
//
// النص العربي هنا هو اللي العميل بيقراه، والإنجليزي في
// `section_localization.dart` (kArabicLabelEn) زي باقي الرحلة.
library;

/// اختيار واحد: مفتاحه في الكتالوج، والنص اللي بيتعرض.
class FlowOption {
  const FlowOption(this.key, this.labelAr);

  final String key;
  final String labelAr;
}

/// سؤال واحد في خطوتَي الأسئلة.
class FlowQuestion {
  const FlowQuestion({
    required this.key,
    required this.options,
    this.multi = false,
    this.legacyField,
  });

  /// مفتاح السؤال في الكتالوج: `room.work_type` … إلخ.
  final String key;

  final List<FlowOption> options;

  /// اختيار واحد ولا أكتر.
  final bool multi;

  /// لو السؤال ليه حقل قديم في الأوضة (style/level/doors/needs/appliances)،
  /// الإجابة بتتكتب فيه كمان — السيرفر هو اللي بيحوّلها
  /// لمفاتيح الكتالوج، فمفيش ترجمة مكررة في التطبيق.
  final String? legacyField;

  FlowOption? optionFor(String key) {
    for (final o in options) {
      if (o.key == key) return o;
    }
    return null;
  }

  String labelOf(String key) => optionFor(key)?.labelAr ?? key;
}

// ---------------------------------------------------------------------------
// خطوة ٤: الطراز والخامات
// ---------------------------------------------------------------------------

/// الطراز: نفس `room.style`.
const FlowQuestion kStyleQuestion = FlowQuestion(
  key: 'room.style',
  legacyField: 'style',
  options: <FlowOption>[
    FlowOption('modern', 'مودرن'),
    FlowOption('classic', 'كلاسيك'),
    FlowOption('unsure', 'مش متأكد'),
  ],
);

/// فئة الخامة: نفس `room.level`، بأسماء التصميم. «اقتصادي» موجود في
/// الكتالوج للإجابات القديمة، وبيتخفي من الشاشة.
const FlowQuestion kLevelQuestion = FlowQuestion(
  key: 'room.level',
  legacyField: 'level',
  options: <FlowOption>[
    FlowOption('balanced', 'متوسطة'),
    FlowOption('premium', 'عالية'),
    FlowOption('recommend', 'رشّح لي'),
  ],
);

/// نوع الشغل: سؤال جديد، بيتخزن في الإجابات.
const FlowQuestion kWorkTypeQuestion = FlowQuestion(
  key: 'room.work_type',
  options: <FlowOption>[
    FlowOption('pressed_paint', 'كبس ودهان'),
    FlowOption('counter', 'كونتر'),
    FlowOption('recommend', 'رشّح لي'),
  ],
);

/// الشكل: لون سادة ولا خشابي.
const FlowQuestion kLookQuestion = FlowQuestion(
  key: 'room.finish_look',
  options: <FlowOption>[
    FlowOption('solid_color', 'لون سادة'),
    FlowOption('wood_grain', 'خشابي'),
    FlowOption('recommend', 'رشّح لي'),
  ],
);

/// اللمعة.
const FlowQuestion kGlossQuestion = FlowQuestion(
  key: 'room.gloss',
  options: <FlowOption>[
    FlowOption('glossy', 'لامع'),
    FlowOption('matte', 'مطفي'),
    FlowOption('semi_gloss', 'نص لمعة'),
    FlowOption('recommend', 'رشّح لي'),
  ],
);

/// العلوي: لحد السقف، عادي، ولا من غير.
const FlowQuestion kTopCabinetsQuestion = FlowQuestion(
  key: 'room.top_cabinets',
  options: <FlowOption>[
    FlowOption('to_ceiling', 'لحد السقف'),
    FlowOption('normal', 'عادي'),
    FlowOption('none', 'من غير'),
  ],
);

/// الرخامة: مش داخل التسعير، والاختيار بيوصف الشكل بس.
const FlowQuestion kCountertopQuestion = FlowQuestion(
  key: 'room.countertop',
  options: <FlowOption>[
    FlowOption('marble', 'رخام'),
    FlowOption('granite', 'جرانيت'),
    FlowOption('quartz', 'كوارتز'),
    FlowOption('recommend', 'رشّح لي'),
  ],
);

/// فتح الأبواب: الدريسنج بس.
const FlowQuestion kDoorsQuestion = FlowQuestion(
  key: 'room.doors',
  legacyField: 'doors',
  options: <FlowOption>[
    FlowOption('sliding', 'سحاب جرار'),
    FlowOption('hinged', 'مفصلي'),
    FlowOption('unsure', 'مش متأكد · انصحوني'),
  ],
);

/// أسئلة خطوة «الطراز والخامات» لكل أوضة، بالترتيب اللي في التصميم.
/// «خامة الضلف» اتشالت بقرار المالك. العلوي والرخامة مطبخ بس،
/// وفتح الأبواب للدريسنج بس.
List<FlowQuestion> finishQuestionsFor(String roomNameAr) => <FlowQuestion>[
      kStyleQuestion,
      kLevelQuestion,
      kWorkTypeQuestion,
      kLookQuestion,
      kGlossQuestion,
      if (roomNameAr.trim() == kKitchenRoomName) kTopCabinetsQuestion,
      if (roomNameAr.trim() == kKitchenRoomName) kCountertopQuestion,
      if (roomNameAr.trim() == kDoorsRoomName) kDoorsQuestion,
    ];

// ---------------------------------------------------------------------------
// خطوة ٥: الاستخدام والأجهزة
// ---------------------------------------------------------------------------

/// الأجهزة موجودة ولا لسه: سؤال جديد.
const FlowQuestion kAppliancesExistQuestion = FlowQuestion(
  key: 'room.appliances_exist',
  options: <FlowOption>[
    FlowOption('yes', 'نعم موجودة'),
    FlowOption('no', 'لأ لسه'),
  ],
);

/// الأجهزة الكهربائية: نفس `room.appliances`، بنفس ترتيب التصميم.
const FlowQuestion kAppliancesQuestion = FlowQuestion(
  key: 'room.appliances',
  legacyField: 'appliances',
  multi: true,
  options: <FlowOption>[
    FlowOption('stove', 'بوتاجاز'),
    FlowOption('oven', 'فرن بلت إن'),
    FlowOption('microwave', 'ميكروويف بلت إن'),
    FlowOption('hood', 'شفاط'),
    FlowOption('dishwasher', 'غسالة أطباق'),
    FlowOption('fridge', 'ثلاجة'),
    FlowOption('freezer_drawer', 'ديب فريزر'),
    FlowOption('sink', 'حوض'),
    FlowOption('under_sink_heater', 'سخان صغير تحت الحوض'),
    FlowOption('water_filter', 'فلتر مياه'),
    FlowOption('washing_machine', 'غسالة ملابس'),
  ],
);

/// أسئلة خطوة «الاستخدام والأجهزة». الاحتياجات (needs) بتيجي من لستة
/// الأوضة نفسها في `section_content.dart`، فمش متكررة هنا — ومنها
/// «أدراج» و«ضلف» بعد ما سؤال التخزين اتدمج فيها بقرار المالك.
List<FlowQuestion> usageQuestionsFor(String roomNameAr) {
  final kitchen = roomNameAr.trim() == kKitchenRoomName;
  return <FlowQuestion>[
    if (kitchen) kAppliancesExistQuestion,
    if (kitchen) kAppliancesQuestion,
  ];
}

/// اسم المطبخ في الكتالوج — المفتاح اللي أسئلته بتتسأل.
const String kKitchenRoomName = 'المطبخ';

/// الدريسنج: سؤال فتح الأبواب.
const String kDoorsRoomName = 'دريسنج';
