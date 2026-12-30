/// نصوص شاشات الخطأ البديلة (الشاشة اللي بتترسم مكان شاشة كسرت).
///
/// مكتوبة هنا بالعربي والإنجليزي مع بعض، ومش بتعتمد على AppLocalizations،
/// لأن الشاشات دي بتشتغل لما الشجرة نفسها واقعة وممكن الـLocalizations ميكونش
/// موجود. العربي هنا هو نفسه اللي كان مكتوب في الودجت بالحرف.
library;

abstract final class BrokenViewStrings {
  static const String problemTitleAr = 'حصلت مشكلة';
  static const String problemTitleEn = 'Something went wrong';

  static const String problemBodyAr =
      'حصلت مشكلة مش متوقعة في الشاشة دي. جرّب تاني، ولو فضلت أعد تشغيل الشاشة.';
  static const String problemBodyEn =
      'This screen hit an unexpected problem. Try again, and if it stays, '
      'restart the screen.';

  static const String retryAr = 'جرّب تاني';
  static const String retryEn = 'Try again';

  static const String restartAr = 'إعادة تشغيل الشاشة';
  static const String restartEn = 'Restart the screen';

  static const String routeTitleAr = 'الصفحة دي مش موجودة';
  static const String routeTitleEn = 'This page does not exist';

  static const String routeBodyAr =
      'يمكن اللينك قديم أو الصفحة اتشالت. ارجع للرئيسية وكمّل من هناك.';
  static const String routeBodyEn =
      'The link may be old, or the page was removed. Go back to the home page '
      'and continue from there.';

  static const String homeAr = 'الرئيسية';
  static const String homeEn = 'Home';

  static const String retryLaterAr = 'جرّب تاني كمان شوية.';
  static const String retryLaterEn = 'Try again in a moment.';

  /// النص حسب اتجاه الشاشة.
  static String pick(bool rtl, String ar, String en) => rtl ? ar : en;
}
