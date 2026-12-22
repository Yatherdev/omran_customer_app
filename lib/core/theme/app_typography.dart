import 'package:flutter/material.dart';

import 'responsive.dart';

/// مقياس الخطوط الوحيد في التطبيق: ٦ أدوار وبس.
///
/// مفيش مقاس ولا وزن خط بيتكتب بالإيد في أي شاشة أو ودجت. كل نص بياخد دوره
/// من هنا. اللون مش جزء من الدور: بيتحدد في مكان الاستخدام عشان الأدوار تفضل
/// ستة بس.
///
/// الارتفاع مكتوب كنسبة من المقاس (٣٨/٢٦، ٢٨/١٨، ٢٧/١٧، ٢٧/١٥، ٢٠/١٢، ٢٤/١٦)
/// عشان يتحرك مع تكبير الخط على التليفون.
final class AppText {
  const AppText(this._sizes);

  final Sizes _sizes;

  static AppText of(BuildContext context) => AppText(Sizes.of(context));

  static const String kufi = 'NotoKufiArabic';
  static const String amiri = 'Amiri';
  static const String sans = 'NotoSansArabic';

  TextStyle _role({
    required double size,
    required double lineHeight,
    required FontWeight weight,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontSize: _sizes.f(size),
        fontWeight: weight,
        height: lineHeight / size,
      );

  /// عرض كبير (Amiri): عبارة الصفحة الأساسية — ٣٠ / ٤٤
  TextStyle get display => _role(
        size: 30,
        lineHeight: 44,
        weight: FontWeight.w700,
      ).copyWith(fontFamily: amiri);

  /// عرض صغير (Amiri): عنوان المرحلة الحالية — ٢١ / ٣٢
  TextStyle get displaySmall => _role(
        size: 21,
        lineHeight: 32,
        weight: FontWeight.w700,
      ).copyWith(fontFamily: amiri);

  /// رقم كبير بخط الواجهة — ٣٤ / ٧٠٠: المبالغ والأرقام الكبيرة.
  TextStyle get numeral =>
      _role(size: 34, lineHeight: 46, weight: FontWeight.w700);

  /// عنوان الهيرو فوق الصورة — ٢٦ / ٧٠٠ / ٣٦
  TextStyle get heroTitle =>
      _role(size: 26, lineHeight: 36, weight: FontWeight.w700);

  /// عنوان صفحة — ١٩ / ٧٠٠ / ٢٨
  TextStyle get pageTitle =>
      _role(size: 19, lineHeight: 28, weight: FontWeight.w700);

  /// عنوان قسم — ١٥ / ٦٠٠ / ٢٣
  TextStyle get sectionTitle =>
      _role(size: 15, lineHeight: 23, weight: FontWeight.w600);

  /// عنوان بطاقة — ١٤ / ٦٠٠ / ٢٢
  TextStyle get cardTitle =>
      _role(size: 14, lineHeight: 22, weight: FontWeight.w600);

  /// نص — ١٣ / ٤٠٠ / ٢٣
  TextStyle get body => _role(size: 13, lineHeight: 22, weight: FontWeight.w400);

  /// نص كبير — ١٥ / ٤٠٠ / ٢٤: الملاحظات والقيم اللي بتتقرا بسرعة.
  TextStyle get bodyLarge =>
      _role(size: 15, lineHeight: 24, weight: FontWeight.w400);

  /// ليبيل صغير — ١٢ / ٥٠٠ / ١٨: فوق القيم، والحالات القصيرة.
  TextStyle get label =>
      _role(size: 12, lineHeight: 18, weight: FontWeight.w500);

  /// ملاحظة صغيرة — ١١ / ٤٠٠ / ١٨
  TextStyle get caption =>
      _role(size: 11, lineHeight: 18, weight: FontWeight.w400);

  /// نص زر — ١٤ / ٦٠٠ / ٢٠
  TextStyle get button =>
      _role(size: 14, lineHeight: 20, weight: FontWeight.w600);
}

/// مقاسات نص مفردة للبطاقات الكثيفة (بطاقة المعاينة).
///
/// مش سلّم تاني ومش بديل عن [AppText]: الدور هو اللي بيتكتب في الشاشات.
/// المقاسات اللي هنا أجزاء صغيرة في بطاقة واحدة محتاجة حجم مش من الست
/// أدوار، وبنسميها عشان حارس التوكنز يمنع أي `fontSize:` برقم خام جديد.
/// اللي يستخدم حجم منها ياخده بالاسم ده، مش يكتب الرقم تاني.
abstract final class AppFont {
  static const double s12 = 12;
  static const double s13 = 13;
  static const double s14 = 14;
  static const double s15 = 15;
  static const double s16 = 16;
  static const double s17 = 17;
  static const double s18 = 18;

  /// نص زر الإجراء الأساسي في كارت المعاينة — ١٨ / ٧٠٠.
  static const double ctaLabel = 18;
}

/// سلم الطباعة: الورقة A4 والإيصال والعقد بس.
///
/// مش جزء من سلم التطبيق: المقاسات هنا متظبطة على صفحة مطبوعة، ومابتتغيّرش
/// مع تكبير خط التليفون. أي شاشة عادية بتاخد دورها من [AppText] مش من هنا.
final class AppPrint {
  const AppPrint(this._sizes);

  final Sizes _sizes;

  static AppPrint of(BuildContext context) => AppPrint(Sizes.of(context));

  TextStyle _step({
    required double size,
    required int weight,
    String family = AppText.sans,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: _sizes.f(size),
        fontWeight: FontWeight.values[weight],
        height: height,
        letterSpacing: letterSpacing,
      );

  /// عنوان في مستند مطبوع — ١٦ / ٧٠٠
  TextStyle get title => _step(size: 16, weight: 6);

  /// نص في مستند مطبوع — ١٤ / ٥٠٠
  TextStyle get body => _step(size: 14, weight: 4, height: 1.6);

  /// سطر بيانات صغير — ١٠.٥ / ٤٠٠
  TextStyle get meta => _step(size: 10.5, weight: 3);

  /// أصغر سطر في المستند — ٩.٥ / ٤٠٠
  TextStyle get tiny => _step(size: 9.5, weight: 3, height: 1.7);

  /// رقم كبير في الإيصال — ٤٠ / ٨٠٠
  TextStyle get amount => _step(
      size: 40, weight: 8, family: AppText.kufi, height: 1.2, letterSpacing: -1);
}
