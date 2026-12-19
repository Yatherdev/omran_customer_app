// The sections the customer sees, in screen order.
// «فرش أثاث كامل» stays in this list (the home card and the room picker read
// its title/caption from here) but showInGrid = false keeps it off the
// section screen. Retired database rows stay hidden via
// customer_visible = false — never delete them, never list them here.

import '../formatters.dart';
import 'app_icons.dart';

class OmranSection {
  const OmranSection({
    required this.id,
    required this.title,
    required this.caption,
    required this.icon,
    required this.image,
    required this.fieldCount,
    required this.questionCount,
    this.captionOverride,
    this.wide = false,
    this.showInGrid = true,
  });

  final String id;
  final String title;

  /// The customer's own words about what comes next. Used where a sentence is
  /// wanted instead of a count.
  final String caption;
  final String icon;

  /// رسمة الأثاث اللي على كارت القسم — من التصميم المعتمد، مش أيقونة مسطحة.
  final String image;

  /// How many measurement fields this section asks for, and how many questions.
  /// These two numbers are the section's own data: the card caption is derived
  /// from them, so a count can never drift from the section it describes.
  final int fieldCount;
  final int questionCount;

  /// Set only where a count is wrong: a list of rooms, or a photo-only flow.
  final String? captionOverride;

  final bool wide;

  /// False for entries that live outside the section grid: «فرش أثاث كامل»
  /// enters through the home card and the room picker, never a grid tile.
  final bool showInGrid;

  static String _plural(int n, String one, String two, String many) {
    if (n == 1) return one;
    if (n == 2) return two;
    return '${arDigits(n)} $many';
  }

  /// The line under the section name on its card.
  String get cardCaption {
    final override = captionOverride;
    if (override != null) return override;
    final fields = _plural(fieldCount, 'حقل واحد', 'حقلين', 'حقول');
    final questions =
        questionCount == 0 ? 'من غير أسئلة' : _plural(questionCount, 'سؤال واحد', 'سؤالين', 'أسئلة');
    return '$fields · $questions';
  }
}

const omranSections = <OmranSection>[
  OmranSection(
    id: 'kitchen',
    title: 'المطبخ',
    caption: 'دواليب وأجهزة ومقاسات الحوائط',
    fieldCount: 4,
    questionCount: 3,
    icon: OmranIcons.kitchen,
    image: 'assets/sections/kitchen.png',
  ),
  OmranSection(
    id: 'dressing',
    title: 'دريسنج',
    caption: 'دواليب ومقاسات الحائط وفتح الأبواب',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.bed,
    image: 'assets/sections/closet.png',
  ),
  OmranSection(
    id: 'bedroom',
    title: 'أوضة نوم',
    caption: 'السرير والتسريحة والمقاسات',
    fieldCount: 2,
    questionCount: 1,
    icon: OmranIcons.bed,
    image: 'assets/sections/bedroom.png',
  ),
  OmranSection(
    id: 'kids',
    title: 'غرفة أطفال',
    caption: 'آمنة وتكبر مع الطفل',
    fieldCount: 3,
    questionCount: 3,
    icon: OmranIcons.bed,
    image: 'assets/sections/bedroom.png',
  ),
  OmranSection(
    id: 'sofa',
    title: 'ركنة أو أنتريه',
    caption: 'مساحة الحوائط والممر',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.sofa,
    image: 'assets/sections/sofa.png',
  ),
  OmranSection(
    id: 'dining',
    title: 'سفرة',
    caption: 'عدد الكراسي ومساحة الحركة',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.chair,
    image: 'assets/sections/dining.png',
  ),
  OmranSection(
    id: 'tv',
    title: 'وحدة تليفزيون',
    caption: 'طول الحائط والفتحات',
    fieldCount: 3,
    questionCount: 3,
    icon: OmranIcons.tv,
    image: 'assets/sections/tv-unit.png',
  ),
  // «أخرى» زي أي قسم بالظبط (قرار أحمد): مقاسات وأسئلة وميزانية، مش مسار
  // «صورة وملاحظات». الكابشن بيتحسب من نفس الأرقام اللي المسار بيسألها:
  // ٣ مقاسات (الحوائط/السقف/العمق) وسؤالين (الطراز والمستوى).
  OmranSection(
    id: 'other',
    title: 'أخرى',
    caption: 'أي حاجة مش من الأقسام: كرسي، رف، أي حاجة',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.plus,
    image: 'assets/sections/special_design.png',
  ),
];
