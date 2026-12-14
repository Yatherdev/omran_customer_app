// خطوات الطلب وموقع الأوضة: مصدر واحد للشريطين وللهيدر.
// مفيش رقم مكتوب بإيد في أي شاشة، ومفيش «من ٥» ثابتة، ومفيش نسبة مئوية.
import '../../../theme/app_tokens.dart';

/// أسماء الخطوات زي ما بتظهر في الهيدر.
abstract final class StepName {
  // طلب قسم واحد أو أوضة واحدة.
  static const design = 'التصميم';
  static const place = 'المكان';
  static const details = 'التفاصيل';
  static const review = 'المراجعة';
  static const followUp = 'المتابعة';

  // الأوضة الواحدة في طلب الفرش الكامل.
  static const roomPhotos = 'الصور';
  static const roomPlace = 'المكان';
  static const roomQuestions = 'الأسئلة';
  static const roomSize = 'المقاسات';
  static const roomNotes = 'الملاحظات';

  // طلب الأوضة الواحدة: التمانية خطوات.
  static const photoNotes = 'ملاحظاتك';
  static const room = 'الأوضة';
  static const notesAndVisit = 'ملاحظاتك وموعدك';
}

/// الشريط اللي تحت: خطوات الطلب الواحد، أو خطوات الأوضة الواحدة.
class OrderSteps {
  const OrderSteps(this.names);

  /// اسم كل خطوة. طول اللستة هو عدد أجزاء الشريط.
  final List<String> names;

  int get total => names.length;

  /// رقم الخطوة يبدأ من ١. لو الرقم غلط بنقرّبه بدل ما نرمي استثناء.
  int clampStep(int step) => step < 1 ? 1 : (step > total ? total : step);

  String nameAt(int step) => names[clampStep(step) - 1];

  /// «الخطوة التالتة من خمس · الأسئلة»
  String subtitle(int step) {
    final s = clampStep(step);
    return 'الخطوة ${arOrdinal(s)} من ${arCount(total)} · ${names[s - 1]}';
  }

  /// طلب قسم واحد أو أوضة واحدة: خمس خطوات.
  static const single = OrderSteps(<String>[
    StepName.design,
    StepName.place,
    StepName.details,
    StepName.review,
    StepName.followUp,
  ]);

  /// الأوضة الواحدة في طلب الفرش الكامل: خمس خطوات، وبتتكرر لكل أوضة.
  static const room = OrderSteps(<String>[
    StepName.roomPhotos,
    StepName.roomPlace,
    StepName.roomQuestions,
    StepName.roomSize,
    StepName.roomNotes,
  ]);

  /// طلب الأوضة الواحدة: تمانية خطوات. التصميم وملاحظاته الأول، وبعدهم المكان
  /// واختيار الأوضة، وبعدها أسئلة الأوضة ومقاساتها وملاحظاتها، وفي الآخر
  /// ملاحظات الطلب وموعده.
  static const singleRoom = OrderSteps(<String>[
    StepName.design,         // التصميم
    StepName.photoNotes,     // ملاحظاتك
    StepName.place,          // المكان
    StepName.room,           // الأوضة
    StepName.roomQuestions,  // الأسئلة
    StepName.roomSize,       // المقاسات
    StepName.roomNotes,      // الملاحظات
    StepName.notesAndVisit,  // ملاحظاتك وموعدك
  ]);
}

/// موقع العميل في طلب الفرش الكامل: أي أوضة من كام، واسمها.
/// الشريط اللي فوق بيقرا منها، والهيدر بيكتب منها السطر التاني.
class RoomProgress {
  const RoomProgress({
    required this.index,
    required this.total,
    required this.name,
  });

  /// رقم الأوضة، يبدأ من ١.
  final int index;
  final int total;
  final String name;

  /// «الغرفة التانية من تلاتة · المطبخ»
  String get line => 'الغرفة ${arOrdinal(index)} من ${arCount(total)} · $name';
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
  8: 'التامنة',
  9: 'التاسعة',
  10: 'العاشرة',
  11: 'الحادية عشرة',
  12: 'التانية عشرة',
  13: 'التالتة عشرة',
  14: 'الرابعة عشرة',
  15: 'الخامسة عشرة',
  16: 'السادسة عشرة',
  17: 'السابعة عشرة',
  18: 'التامنة عشرة',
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

/// «التالتة». فوق العشرين بيرجع أرقام، عشان مفيش طلب بيوصلها.
String arOrdinal(int n) => _ordinal[n] ?? arDigits(n);

/// «خمس».
String arCount(int n) => _count[n] ?? arDigits(n);
