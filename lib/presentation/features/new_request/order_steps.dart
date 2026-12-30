import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
import 'section_localization.dart';
// شكل شريط الخطوات اللي بيتعرض تحت الهيدر.
//
// الملف ده مالوش أي تعريف للخطوات. قايمة الخطوات نفسها — أسماؤها وترتيبها
// ورقم كل واحدة — في journey_steps.dart ومالهاش نسخة تانية في أي مكان.
// كل اللي هنا: شكل الشريط (عدد الأجزاء) وسطر «الخطوة كذا من كذا».

/// خطوات الطلب زي ما الشريط بيرسمها: اسم لكل جزء، والعدد هو طول اللستة.
class OrderSteps {
  const OrderSteps(this.names);

  final List<String> names;

  int get total => names.length;

  /// رقم الخطوة يبدأ من ١. لو الرقم غلط بنقرّبه بدل ما نرمي استثناء.
  int clampStep(int step) => step < 1 ? 1 : (step > total ? total : step);

  String nameAt(int step) => names[clampStep(step) - 1];

  /// «Step 3 of 9 · Questions» — the same line in the customer's language.
  String subtitleFor(AppLocalizations l10n, int step) {
    if (l10n.localeName != 'en') return subtitle(step);
    final s = clampStep(step);
    return l10n.stepOfTotal('$s', '$total', englishLabel(names[s - 1]));
  }

  /// «الخطوة التالتة من خمس · الأسئلة»
  String subtitle(int step) {
    final s = clampStep(step);
    return 'الخطوة ${arOrdinal(s)} من ${arCount(total)} · ${names[s - 1]}';
  }
}

/// الأرقام بالحروف. العميل بيقرا «التالتة من خمس»، مش «٣ من ٥»:
/// الأرقام العربي على ١٠.٥ بكسل بتتقري غلط (الخمسة بتشبه الصفر).
const _ordinal = <int, String>{
  1: 'الأولى',
  2: 'التانية',
  3: 'التالتة',
  4: 'الرابعة',
  5: 'الخامسة',
  6: 'السادسة',
  7: 'السابعة',
  8: 'الثامنة',
  9: 'التاسعة',
  10: 'العاشرة',
  11: 'الحادية عشرة',
  12: 'التانية عشرة',
  13: 'التالتة عشرة',
  14: 'الرابعة عشرة',
  15: 'الخامسة عشرة',
  16: 'السادسة عشرة',
  17: 'السابعة عشرة',
  18: 'الثامنة عشرة',
  19: 'التاسعة عشرة',
  20: 'العشرين',
};

const _count = <int, String>{
  1: 'واحد',
  2: 'اتنين',
  3: 'تلاتة',
  4: 'أربعة',
  5: 'خمس',
  6: 'ست',
  7: 'سبع',
  8: 'تمانية',
  9: 'تسعة',
  10: 'عشرة',
  11: 'حداشر',
  12: 'اتناشر',
  13: 'تلتاشر',
  14: 'أربعتاشر',
  15: 'خمستاشر',
  16: 'ستاشر',
  17: 'سبعتاشر',
  18: 'تمنتاشر',
  19: 'تسعتاشر',
  20: 'عشرين',
};

/// «كمّل للمكان» / «كمّل لملاحظات الصور» / «كمّل للأسئلة».
/// اللام بتدخل على اسم الخطوة صح: «ال» بعد اللام بتبقى «لل». والاسم جاي من
/// خطة الرحلة نفسها، فالنص عمره ما يختلف عن الخطوة اللي بتتفتح فعلًا.
String nextStepLabel(String next) {
  if (next.isEmpty) return 'كمّل';
  final word = next.startsWith('ال') ? next.substring(1) : next;
  return 'كمّل ل$word';
}

/// «Continue to the place» — نفس الزرار في لغة العميل.
String nextStepLabelFor(AppLocalizations l10n, String next) {
  if (l10n.localeName != 'en') return nextStepLabel(next);
  if (next.isEmpty) return l10n.continueButton;
  final label = englishLabel(next);
  final lowered = label.isEmpty
      ? label
      : label[0].toLowerCase() + label.substring(1);
  return l10n.continueToStep(lowered);
}

/// «التالتة». فوق العشرين بيرجع أرقام، لأن أطول رحلة ممكنة بتعدي العشرين.
String arOrdinal(int n) => _ordinal[n] ?? arDigits(n);

/// «خمس». فوق العشرين بيرجع أرقام.
String arCount(int n) => _count[n] ?? arDigits(n);
