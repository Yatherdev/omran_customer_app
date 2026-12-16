// موضع دبوس الملاحظة على الصورة.
//
// السيرفر بيبعت الإحداثيات نسبة من ٠ لـ١، والصورة على الشاشة ليها مقاس
// حقيقي (constraints). الضرب في رقم ثابت (٣٠٠ × ٢٢٥) كان بيزح الدبوس على كل
// مقاس شاشة مختلف. الدالتين دول هما الحساب الوحيد، وبيتستخدموا في شاشة
// المراجعة وشاشة ملاحظات الخبير بنفس الطريقة.

/// يسار الدبوس: النسبة × عرض الصورة، ناقص نص الدبوس عشان يتوسّط النقطة.
double pinLeft(double fractionX, double width, double pinSize) =>
    _safeFraction(fractionX) * width - pinSize / 2;

/// فوق الدبوس: النسبة × ارتفاع الصورة، ناقص نص الدبوس.
double pinTop(double fractionY, double height, double pinSize) =>
    _safeFraction(fractionY) * height - pinSize / 2;

/// نسبة غلط (أقل من صفر، أكبر من واحد، أو NaN) بتتظبط على الحد بدل ما
/// الدبوس يطلع برة الصورة أو الشاشة ترمي.
double _safeFraction(double value) {
  if (value.isNaN) return 0;
  if (value < 0) return 0;
  if (value > 1) return 1;
  return value;
}
