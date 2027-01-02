import '../widgets/app_field.dart';

/// Section questions shared by the single-section flow and the per-room
/// full-furnishing loop. Labels match the kit's screens word for word.

const Map<String, List<String>> needsBySection = {
  'المطبخ': [
    'جزيرة وسطية',
    'بار',
    'تخزين إضافي',
    'أدراج',
    'ضلف',
    'أجهزة مدمجة',
    'إضاءة تحت الدولاب',
  ],
  'دريسنج': ['تخزين إضافي', 'مرايا'],
  'أوضة نوم': ['تسريحة', 'إضاءة'],
  'غرفة أطفال': ['سرير بدورين', 'مكتب دراسة', 'تخزين تحت السرير', 'رفوف مثبتة'],
  'ركنة أو أنتريه': ['ركنة', 'أنتريه', 'طاولة صغيرة', 'تخزين تحت الكنب'],
  'سفرة': ['عدد الكراسي', 'تخزين أطباق', 'تمديد'],
};

/// مقاسات الرخام اتشالت من صفحة المقاسات بقرار المالك، فمش بتتعرض ولا
/// بتتحسب في المراجعة ولا بتطبع في ورقة الطلب — حتى لو طلب قديم لسه
/// مخزّن قيمتها.
const Set<String> kRemovedMeasurementFields = <String>{
  'marble_width',
  'marble_length',
};

const List<String> priorities = [
  'أعلى جودة',
  'أفضل استغلال للمساحة',
  'أنيق وعصري',
  'أقل تكلفة',
  'سهل التنظيف',
];

const List<({String id, String label})> budgets = [
  (id: 'lowest', label: 'أقل تكلفة ممكنة'),
  (id: 'medium', label: 'متوسطة'),
  (id: 'higher', label: 'مستعد أدفع مقابل جودة أعلى'),
  (id: 'undecided', label: 'لسه مش محدد'),
];

const List<({String id, String label, String caption})> doorSwingOptions = [
  (
    id: 'hinged',
    label: 'باب بيفتح على الحائط',
    caption: 'مفصلي، بيفتح للبرة فمحتاج مساحة فتح قدامه.',
  ),
  (
    id: 'sliding',
    label: 'سحّاب',
    caption: 'بيوفر المساحة اللي قدام الدولاب. محتاج عرض الحائط كامل.',
  ),
  (
    id: 'open',
    label: 'مفتوح من غير أبواب',
    caption: 'رفوف مفتوحة، أسهل في الوصول وأصعب في التنضيف.',
  ),
  (
    id: 'unsure',
    label: 'مش متأكد · انصحوني',
    caption: 'الخبير بيشوف المكان ويقول الأنسب.',
  ),
];

/// Sections that get the door-swing screen: dressing and the TV unit only.
const Set<String> sectionsWithDoors = {'دريسنج', 'وحدة تليفزيون'};

/// True when the needs screen runs for this section. The kit skips it for
/// وحدة تليفزيون and has no list for أخرى.
bool sectionHasNeeds(String sectionTitle) =>
    needsBySection.containsKey(sectionTitle);

/// Section id → categories.name_ar. The theme lists English ids; the database
/// stores Arabic names. This map is the only place they meet.
const Map<String, String> sectionCategoryName = {
  'kitchen': 'المطبخ',
  'dressing': 'دريسنج',
  'bedroom': 'أوضة نوم',
  'kids': 'غرفة أطفال',
  'sofa': 'ركنة أو أنتريه',
  'dining': 'سفرة',
  'tv': 'وحدة تليفزيون',
  'other': 'أخرى',
};

/// One measurement field, already filled with a typical value.
class DimensionField {
  const DimensionField({
    required this.label,
    this.key,
    this.initial = '',
    this.source = FieldSource.estimated,
    this.optional = false,
  });

  final String label;

  /// Stable key for request_field_values; falls back to the label.
  final String? key;

  /// الرقم التقديري اللي بيظهر جاهز في الخانة. العميل بيعدّله.
  final String initial;
  final FieldSource source;
  final bool optional;
}

List<DimensionField> dimensionsFor(String sectionId) {
  switch (sectionId) {
    case 'bedroom':
      return const [
        DimensionField(label: 'مقاس المرتبة', initial: '160'),
        DimensionField(label: 'ارتفاع السقف', initial: '270', optional: true),
      ];
    case 'dressing':
      return const [
        DimensionField(label: 'عرض الحائط', initial: '300'),
        DimensionField(label: 'طول الدولاب', initial: '240'),
        DimensionField(label: 'عمق الدولاب', initial: '60'),
      ];
    case 'kids':
      return const [
        DimensionField(label: 'عرض الحائط', initial: '280'),
        DimensionField(label: 'عمق التخزين', initial: '60'),
        DimensionField(label: 'مقاس السرير', initial: '120'),
        DimensionField(label: 'ارتفاع السقف', initial: '270', optional: true),
      ];
    case 'sofa':
      return const [
        DimensionField(label: 'مساحة الحوائط', initial: '320'),
        DimensionField(label: 'المساحة اللازمة', initial: '250'),
      ];
    case 'dining':
      return const [
        DimensionField(label: 'طول الطربيزة', initial: '160'),
        DimensionField(label: 'عرض الطربيزة', initial: '90'),
        DimensionField(label: 'مساحة الحركة', initial: '90', optional: true),
      ];
    case 'tv':
      return const [
        DimensionField(label: 'عرض وحدة التليفزيون', initial: '240'),
        DimensionField(label: 'العمق', initial: '45'),
        DimensionField(label: 'الارتفاع', initial: '200'),
      ];
    case 'other':
      // Generic room measurements for any picked room that has no field set
      // of its own (the kit's own words: walls, ceiling, depth).
      // «أخرى» بيمشي المسار الكامل زي أي قسم، فبياخد نفس المقاسات العامة —
      // مفيش حقل مخترع لشغل مش معروف (كرسي، رف، أي حاجة).
      return const [
        DimensionField(label: 'الحوائط', initial: '300'),
        DimensionField(label: 'ارتفاع السقف', initial: '270'),
        DimensionField(label: 'العمق', initial: '60'),
      ];
    case 'kitchen':
      return const [
        DimensionField(label: 'الحوائط', initial: '300'),
        DimensionField(label: 'ارتفاع السقف', initial: '270'),
        DimensionField(label: 'العمق', initial: '60'),
        DimensionField(label: 'الرخام', initial: '60', optional: true),
      ];
    default:
      return const [
        DimensionField(label: 'عرض الحائط', initial: '300'),
        DimensionField(label: 'طول الدولاب', initial: '240'),
        DimensionField(label: 'عمق الدولاب', initial: '60'),
      ];
  }
}
