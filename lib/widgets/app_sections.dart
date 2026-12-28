// The sections the customer sees, in screen order.
// Retired database rows stay hidden via customer_visible = false — never
// delete them, never list them here.

import '../core/formatters.dart';
import '../l10n/app_localizations.dart';
import '../presentation/features/new_request/section_localization.dart';
import 'app_icons.dart';

class OmranSection {
  const OmranSection({
    required this.id,
    required this.title,
    required this.caption,
    required this.icon,
    required this.fieldCount,
    required this.questionCount,
    this.captionOverride,
  });

  final String id;
  final String title;

  /// The customer's own words about what comes next. Used where a sentence is
  /// wanted instead of a count.
  final String caption;
  final String icon;

  /// How many measurement fields this section asks for, and how many questions.
  /// These two numbers are the section's own data: the card caption is derived
  /// from them, so a count can never drift from the section it describes.
  final int fieldCount;
  final int questionCount;

  /// Set only where a count is wrong: a list of rooms, or a photo-only flow.
  final String? captionOverride;

  static String _plural(int n, String one, String two, String many) {
    if (n == 1) return one;
    if (n == 2) return two;
    return '${arDigits(n)} $many';
  }

  /// The section name in the customer's language. [title] stays the Arabic
  /// value because it is also the key the database and the flow match on.
  String titleFor(AppLocalizations l10n) =>
      l10n.localeName == 'en' ? (kSectionTitleEn[id] ?? title) : title;

  /// The line under the name on the card, in the customer's language.
  String captionFor(AppLocalizations l10n) =>
      l10n.localeName == 'en' ? (kSectionCaptionEn[id] ?? caption) : caption;

  /// The count line under the name, in the customer's language. The numbers
  /// come from the section itself, so a count can never drift from it.
  String cardCaptionFor(AppLocalizations l10n) {
    final override = captionOverride;
    if (l10n.localeName == 'en') {
      if (override != null) return englishLabel(override);
      final fields = fieldCount == 1 ? '1 field' : '$fieldCount fields';
      final questions = questionCount == 0
          ? 'no questions'
          : (questionCount == 1 ? '1 question' : '$questionCount questions');
      return '$fields · $questions';
    }
    if (override != null) return override;
    final fields = _plural(fieldCount, 'حقل واحد', 'حقلين', 'حقول');
    final questions = questionCount == 0
        ? 'من غير أسئلة'
        : _plural(questionCount, 'سؤال واحد', 'سؤالين', 'أسئلة');
    return '$fields · $questions';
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
    caption: 'مطبخ عملي على مقاسك',
    fieldCount: 4,
    questionCount: 3,
    icon: OmranIcons.kitchen,
  ),
  OmranSection(
    id: 'dressing',
    title: 'دريسنج',
    caption: 'تخزين أنيق يناسبك',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.closet,
  ),
  OmranSection(
    id: 'bedroom',
    title: 'أوضة نوم',
    caption: 'راحة تبدأ من هنا',
    fieldCount: 2,
    questionCount: 1,
    icon: OmranIcons.bed,
  ),
  OmranSection(
    id: 'kids',
    title: 'غرفة أطفال',
    caption: 'غرفة آمنة تكبر مع طفلك',
    fieldCount: 3,
    questionCount: 3,
    icon: OmranIcons.bunk,
  ),
  OmranSection(
    id: 'sofa',
    title: 'ركنة أو أنتريه',
    caption: 'قعدة تليق بمساحتك',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.sofa,
  ),
  OmranSection(
    id: 'dining',
    title: 'سفرة',
    caption: 'سفرة تجمعكم براحة',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.table,
  ),
  OmranSection(
    id: 'tv',
    title: 'وحدة تليفزيون',
    caption: 'وحدة تكمّل شكل بيتك',
    fieldCount: 3,
    questionCount: 3,
    icon: OmranIcons.tv,
  ),
  // «أخرى» زي أي قسم بالظبط (قرار أحمد): مقاسات وأسئلة وميزانية، مش مسار
  // «صورة وملاحظات». الكابشن بيتحسب من نفس الأرقام اللي المسار بيسألها:
  // ٣ مقاسات (الحوائط/السقف/العمق) وسؤالين (الطراز والمستوى).
  OmranSection(
    id: 'other',
    title: 'أخرى',
    caption: 'فكرتك تبدأ من هنا',
    fieldCount: 3,
    questionCount: 2,
    icon: OmranIcons.plus,
  ),
];
