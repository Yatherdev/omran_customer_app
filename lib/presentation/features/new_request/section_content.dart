// One place for the content every screen asks for.
// The strings already live in data/section_questions.dart (the approved kit);
// this file gives the room flow the same shape the screens expect.

import '../../../data/section_questions.dart';

export '../../../widgets/app_field.dart' show FieldSource;

/// One measurement of one room.
///
/// Named `RoomFieldDef` so it never collides with the catalogue's own
/// `FieldDef` in `data/models.dart` (that one is a DB row; this one is a
/// screen field).
class RoomFieldDef {
  const RoomFieldDef(
    this.key,
    this.label,
    this.hint, {
    this.required = true,
    this.defaultCm,
  });

  final String key;
  final String label;
  final String hint;
  final bool required;

  /// الرقم التقديري اللي بيظهر جاهز في الشاشة. العميل بيعدّله.
  final int? defaultCm;
}

/// One budget band. The key is what goes to the database.
class BudgetBand {
  const BudgetBand(this.key, this.label);

  final String key;
  final String label;
}

/// Measurements per room, keyed by the section name the customer picked.
/// Built from dimensionsFor() so the room flow and the single-section flow
/// can never drift apart.
final Map<String, List<RoomFieldDef>> kFieldsBySection = {
  // «أخرى» بيمشي نفس مسار أي قسم، وحقوله هي المقاسات العامة اللي أي أوضة
  // مش معروفة بترجع لها (شوف fieldsForRoom).
  for (final entry in sectionCategoryName.entries)
    entry.value: [
      for (final f in dimensionsFor(entry.key))
        RoomFieldDef(
          f.key ?? f.label,
          f.label,
          'سم',
          required: !f.optional,
          // الرقم التقديري المعتمد في الكِت — كل قسم بيفتح مليان،
          // والعميل بيعدّل اللي مش مضبوط.
          defaultCm: int.tryParse(f.initial),
        ),
    ],
};

/// سؤال الخبير: لكل أوضة سطر بيقول الفريق هيسأل عن إيه بعد الطلب.
/// بتتحدث مع كل سؤال حقيقي اتضاف في الشاشة، فمفيش تكرار.
const Map<String, String> kAsksBySection = {
  'المطبخ':
      'أسئلة الفريق: الحوض والشفاط، وقطع البوتاجاز والتفاصيل اللي مش باينة في الصور',
  'دريسنج': 'أسئلة الفريق: قطع الدريسنج والكراسي، وموضع المرايا',
  'أوضة نوم': 'أسئلة الفريق: سرير بدورين؟ مساحة التسريحة؟ وموضع النوافذ',
  'غرفة أطفال': 'أسئلة الفريق: سرير بدورين؟ مكتب دراسة؟ وتخزين تحت السرير؟',
  'ركنة أو أنتريه': 'أسئلة الفريق: ركنة ولا أنتريه؟ وعدد الكراسي',
  'سفرة': 'أسئلة الفريق: تفاصيل الطاولة وموضع الكراسي',
  'وحدة تليفزيون': 'أسئلة الفريق: ارتفاع التليفزيون ومكان الكابلات',
};

/// سطر عام لأي أوضة مش في الخريطة: مفيش أوضة بتسيب من غير توضيح.
const String kGenericAsk =
    'أسئلة الفريق: تفاصيل الأوضة والقطع اللي مش باينة في الصور';

/// Needs per room. Sections not listed here have no needs list: they show
/// measurements only.
const Map<String, List<String>> kNeedsBySection = needsBySection;

/// Priorities, asked once for the whole order.
const List<String> kPriorities = priorities;

/// Approximate budget, asked once for the whole order.
final List<BudgetBand> kBudgets = [
  for (final b in budgets) BudgetBand(b.id, b.label),
];

/// مفتاح ثابت لكل أوضة. بيستخدم في الترتيب والحفظ، عشان أوضتين يفضلوا منفصلين
/// حتى لو ليهم نفس رقم القسم في الداتابيز.
const Map<String, String> kRoomKeys = <String, String>{
  'المطبخ': 'kitchen',
  'أوضة نوم': 'bedroom',
  'دريسنج': 'dressing',
  'غرفة أطفال': 'kids',
  'ركنة أو أنتريه': 'sofa',
  'سفرة': 'dining',
  'وحدة تليفزيون': 'tv',
};

/// محتوى الأوضتين الجديدتين بس. أي أوضة تانية بتقرا من خرايط الكِت اللي فوق.
const Map<String, List<RoomFieldDef>> kRoomFields =
    <String, List<RoomFieldDef>>{
      'أوضة نوم': <RoomFieldDef>[
        RoomFieldDef(
          'room_length',
          'طول الغرفة',
          'من الجدار للجدار',
          defaultCm: 400,
        ),
        RoomFieldDef(
          'room_width',
          'عرض الغرفة',
          'العرض اللي السرير هيتحط فيه',
          defaultCm: 350,
        ),
      ],
      'دريسنج': <RoomFieldDef>[
        RoomFieldDef(
          'wall_length',
          'طول الحائط',
          'أطول حائط في الأوضة',
          defaultCm: 300,
        ),
        RoomFieldDef(
          'depth',
          'العمق المتاح',
          'من الحائط لأول حاجة قدامه',
          defaultCm: 65,
        ),
        RoomFieldDef('ceiling', 'ارتفاع السقف', 'بعد التشطيب', defaultCm: 270),
      ],
    };

const Map<String, List<String>> kRoomNeeds = <String, List<String>>{
  'أوضة نوم': <String>[
    'تخزين تحت السرير',
    'مساحة للمرآة والتسريحة',
    'إضاءة وتشطيب',
  ],
  'دريسنج': <String>['تخزين', 'شكل الأبواب', 'سهولة التنظيف', 'دريسنج مفتوح'],
};

const List<String> kKitchenApplianceOptions = <String>[
  'بوتاجاز',
  'فرن',
  'شفاط',
  'تلاجة',
  'غسالة أطباق',
];

const String kKitchenRoom = 'المطبخ';

/// عدد الكراسي في السفرة بقوا عداد (+ و−)، مش اختيار من اللستة.
const String kChairsRoom = 'سفرة';
const String kChairsNeed = 'عدد الكراسي';

/// سؤال الخبير: محتوى كل أوضة بيتقرا من الخريطة، وأي أوضة مش فيها
/// بتاخد السطر العام — يعني كل أوضة ليها سطر «أسئلة الفريق».
const Map<String, String> kRoomAsks = <String, String>{};

/// الطراز والمستوى بيتسألوا في كل الأوض.

const List<String> kStyles = <String>['مودرن', 'كلاسيك', 'مش متأكد'];

const List<String> kLevels = <String>['اقتصادي', 'متوازن', 'فاخر', 'رشّح لي'];

/// فتح الأبواب: الدريسنج بس، والسؤال بيغيّر المقاس عشان كده جاي قبل المراجعة.
const String kDoorsRoom = 'دريسنج';

const List<String> kDoorOptions = <String>[
  'سحاب جرار',
  'مفصلي',
  'مش متأكد · انصحوني',
];

/// أشكال المطبخ: الشكل بيحدد عدد خانات الجدران في المقاسات.
const String kShapeStraight = 'straight';
const String kShapeL = 'l_shape';
const String kShapeU = 'u_shape';

/// حقول مقاسات المطبخ: الجدران بعدد خانات الشكل اللي العميل اختاره، وبعدها
/// السقف والعمق والرخام (عرض وطول). المفاتيح ثابتة عشان القيمة تفضل
/// مربوطة بالحقل مهما اتغير الشكل.
List<RoomFieldDef> kitchenSizeFields(String shape) {
  // الاسم بيتقال زي ما بنقول: جدار واحد، أو جدار أول وتاني وتالت.
  final walls = switch (shape) {
    kShapeL => const <(String, String, int)>[
        ('wall_1', 'الجدار الأول', 320),
        ('wall_2', 'الجدار التاني', 240),
      ],
    kShapeU => const <(String, String, int)>[
        ('wall_1', 'الجدار الأول', 320),
        ('wall_2', 'الجدار التاني', 240),
        ('wall_3', 'الجدار التالت', 180),
      ],
    _ => const <(String, String, int)>[('wall_1', 'طول الجدار', 320)],
  };
  return <RoomFieldDef>[
      for (final w in walls) RoomFieldDef(w.$1, w.$2, 'سم', defaultCm: w.$3),
      const RoomFieldDef('ceiling', 'ارتفاع السقف', 'بعد التشطيب', defaultCm: 270),
      const RoomFieldDef('depth', 'العمق', 'أقصى عمق للوحدة', defaultCm: 60),
  ];
}

/// مفتاح الأوضة. الأوض المعروفة ليها مفتاح إنجليزي، وأي أوضة تانية بتاخد اسمها
/// نفسه، فمفيش أوضتين بيتكتبوا على بعض.
String roomKeyFor(String nameAr) => kRoomKeys[nameAr] ?? nameAr;

/// مقاسات عامة لأي أوضة الكِت مالوش حقول ليها. دي حقول قسم «أخرى» من
/// الكِت: حوائط، سقف، عمق. مفيش أي حقل مخترع عن شغل الأوضة.
List<RoomFieldDef> _genericRoomFields() =>
    kFieldsBySection['أخرى'] ?? const <RoomFieldDef>[];

/// شرح الكارت تحت اسم القسم — مكان واحد للاتنين (اختيار الأوض والأقسام).
/// «أخرى» بيوعد بمسار قصير (صور وملاحظات)، فالكارت بيقول كده بدل عدد حقول
/// القسم العام.
/// قراءة واحدة لكل شاشة: الأوضتين الجديدتين، وبعدين حقول الكِت، وبعدين
/// المقاسات العامة. يعني مفيش أوضة بترجع فاضية.
List<RoomFieldDef> fieldsForRoom(String nameAr) {
  final own = kRoomFields[nameAr];
  if (own != null && own.isNotEmpty) return own;
  final kit = kFieldsBySection[nameAr];
  if (kit != null && kit.isNotEmpty) return kit;
  return _genericRoomFields();
}

List<String> needsForRoom(String nameAr) {
  final base =
      kRoomNeeds[nameAr] ?? kNeedsBySection[nameAr] ?? const <String>[];
  // «عدد الكراسي» في السفرة مش اختيار من اللستة — ده عداد لوحده في الشاشة.
  if (nameAr == kChairsRoom) {
    return <String>[
      for (final n in base)
        if (n != kChairsNeed) n,
    ];
  }
  return base;
}

String? askForRoom(String nameAr) =>
    kRoomAsks[nameAr] ?? kAsksBySection[nameAr] ?? kGenericAsk;

bool roomHasDoors(String nameAr) => nameAr == kDoorsRoom;

/// كل الأوض ليها أسئلة: الطراز وفئة الخامة على الأقل.
bool roomHasQuestions(String nameAr) => true;
