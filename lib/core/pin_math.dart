// موضع دبوس الملاحظة على الصورة.
//
// السيرفر بيبعت الإحداثيات نسبة من ٠ لـ١، والصورة على الشاشة ليها مقاس
// حقيقي (constraints). الضرب في رقم ثابت (٣٠٠ × ٢٢٥) كان بيزح الدبوس على كل
// مقاس شاشة مختلف. الدالتين دول هما الحساب الوحيد، وبيتستخدموا في شاشة
// المراجعة وشاشة ملاحظات الخبير بنفس الطريقة.

/// يسار الدبوس: النسبة × عرض الصورة، ناقص نص الدبوس عشان يتوسّط النقطة.
///
/// [minFraction]/[maxFraction] بيمنعوا الدبوس يطلع برة حد الصورة لما يكون
/// أكبر من نقطة صغيرة (شاشة ملاحظات الخبير بتستخدم 0.03–0.94).
double pinLeft(
  double fractionX,
  double width,
  double pinSize, {
  double minFraction = 0,
  double maxFraction = 1,
}) =>
    _safeFraction(fractionX, minFraction, maxFraction) * width - pinSize / 2;

/// فوق الدبوس: النسبة × ارتفاع الصورة، ناقص نص الدبوس.
double pinTop(
  double fractionY,
  double height,
  double pinSize, {
  double minFraction = 0,
  double maxFraction = 1,
}) =>
    _safeFraction(fractionY, minFraction, maxFraction) * height - pinSize / 2;

/// نسبة غلط (أقل من صفر، أكبر من واحد، أو NaN) بتتظبط على الحد بدل ما
/// الدبوس يطلع برة الصورة أو الشاشة ترمي.
double _safeFraction(double value, double min, double max) {
  if (value.isNaN) return min;
  if (value < min) return min;
  if (value > max) return max;
  return value;
}
