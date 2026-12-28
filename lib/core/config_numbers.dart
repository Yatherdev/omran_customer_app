// أرقام إعدادات المالك (app_config) بتتحوّل هنا وبس.
// القيمة ممكن تكون نص أو رقم أو فاضية أو placeholder — الشاشة ممنوع
// تخترع رقم من عندها: لو الدالة رجعت null، السطر بيتخفي.
import 'formatters.dart';

/// قيمة عددية صحيحة من app_config، أو null لو مش متظبطة.
/// نص فاضي أو placeholder أو صفر/سالب بيرجّعوا null — رقم عشري
/// بيقرّب للصحيح (٢٤٫٠ = ٢٤).
int? parseConfigCount(Object? raw) {
  if (raw == null) return null;
  final text = (raw is String ? raw : raw.toString()).trim();
  if (text.isEmpty) return null;
  if (text.startsWith('TODO-OWNER')) return null;
  final value = double.tryParse(text);
  if (value == null || value <= 0) return null;
  return value.round();
}

/// «٢٤ ساعة» — الرقم بالعربي زي باقي التطبيق.
String hoursPhrase(int hours) {
  if (hours == 1) return 'ساعة واحدة';
  if (hours == 2) return 'ساعتين';
  return '${formatCountAr(hours)} ساعة';
}

/// «٢٤ ساعة عمل» — لما المقصود مدة شغل مش مدة انتظار.
String workHoursPhrase(int hours) {
  if (hours == 1) return 'ساعة عمل واحدة';
  if (hours == 2) return 'ساعتين عمل';
  return '${formatCountAr(hours)} ساعة عمل';
}

/// نفس الصيغ بلغة الواجهة: العربي زي ما هو، والإنجليزي بكلماته.
String hoursPhraseFor(AppFormats f, int hours) => f.isArabic
    ? hoursPhrase(hours)
    : (hours == 1 ? '1 hour' : '$hours hours');

String workHoursPhraseFor(AppFormats f, int hours) => f.isArabic
    ? workHoursPhrase(hours)
    : (hours == 1 ? '1 working hour' : '$hours working hours');

String daysPhraseFor(AppFormats f, int days) => f.isArabic
    ? daysPhrase(days)
    : (days == 1 ? '1 day' : '$days days');

/// «٧ أيام» / «يوم واحد» / «يومين».
String daysPhrase(int days) {
  if (days == 1) return 'يوم واحد';
  if (days == 2) return 'يومين';
  return '${formatCountAr(days)} أيام';
}
