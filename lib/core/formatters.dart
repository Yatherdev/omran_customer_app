/// Shared formatters for the order journey. كل رقم بيشوفه العميل — فلوس،
/// تواريخ، أعداد — بيتكتب بأرقام عربي-هندية وبفواصل عربية (٬ و ٫).
library;

/// Western -> Arabic-Indic digits. Convert at the edge only:
/// never inside a widget twice, never on an email, phone or password.
String toArabicDigits(String s) => s.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => String.fromCharCode(m.group(0)!.codeUnitAt(0) - 0x30 + 0x0660),
    );

/// 2026-12-07 -> «٧ ديسمبر ٢٠٢٦»
String formatDateAr(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  // القاعدة بترجّع التوقيت UTC، والعميل بيشوف توقيت جهازه.
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  // مسافة غير قابلة للكسر: التاريخ بيتنقل سطر كامل مش بيتقسم.
  return arDigits('${d.day} ${months[d.month - 1]} ${d.year}')
      .replaceAll(' ', '\u00A0');
}

/// ISO -> «٣:٤٠ م»
String formatTimeAr(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return arDigits('$h:$m ${d.hour < 12 ? 'ص' : 'م'}');
}

String formatCountAr(num? n) => n == null ? '' : arDigits('$n');

/// «دلوقتي» / «من ٣ ساعات» / «امبارح» / «من ٣ أيام» / التاريخ بعد أسبوع.
String formatSinceAr(String? iso) {
  final then = DateTime.tryParse(iso ?? '')?.toLocal();
  if (then == null) return '';
  final diff = DateTime.now().difference(then);
  if (diff.inMinutes < 1) return 'دلوقتي';
  if (diff.inHours < 1) {
    return _agoAr(diff.inMinutes, 'دقيقة', 'دقيقتين', 'دقايق');
  }
  if (diff.inHours < 24) {
    return _agoAr(diff.inHours, 'ساعة', 'ساعتين', 'ساعات');
  }
  if (diff.inDays == 1) return 'امبارح';
  if (diff.inDays < 7) return _agoAr(diff.inDays, 'يوم', 'يومين', 'أيام');
  return formatDateAr(iso);
}

/// «من ٣ ساعات» بصيغة العدد اللي تناسب العربي.
String _agoAr(int n, String one, String two, String many) {
  if (n == 1) return 'من $one';
  if (n == 2) return 'من $two';
  return 'من ${arDigits('$n')} $many';
}

/// First 6 chars of the request id, uppercased — the human order ref
/// shown in headers. نص خام: العزل بيحصل وقت العرض بـ[ltrIsolate]، عشان
/// النص اللي بيتشارك أو يتنسخ ما ياخدش رموز تحكم مخفية.
String orderRef(String requestId) {
  final raw = requestId.replaceAll('-', '');
  return (raw.length >= 6 ? raw.substring(0, 6) : raw).toUpperCase();
}

const String kThousandsSep = ',';
const String kDecimalSep = '٫';

String _groupAr(String intPart) {
  // الإشارة والسالب: الأرقام بس هي اللي بتتجمع، عشان -100 ما تطلعش «-,١٠٠».
  final negative = intPart.startsWith('-');
  final digits = negative ? intPart.substring(1) : intPart;
  final buf = StringBuffer();
  if (negative) buf.write('-');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(kThousandsSep);
    buf.write(digits[i]);
  }
  return buf.toString();
}

/// رقم بأرقام عربي-هندية وفاصلة آلاف عادية: 62000 -> «٦٢,٠٠٠»، ٢٫٥ -> «٢٫٥».
///
/// التنسيق الوحيد للأرقام في التطبيق: [formatEgp] للفلوس، [formatCountAr]
/// للأعداد، و[arDigits] للنصوص اللي فيها أرقام. مفيش فورمت تاني بيبني فواصل
/// بنفسه — كل الشاشات بتعدّي من هنا عشان نفس المبلغ يبان بنفس الشكل.
String formatNumberAr(num? n, {int decimals = 0}) {
  if (n == null) return '—';
  final s = n.toStringAsFixed(decimals);
  final dot = s.indexOf('.');
  final intPart = dot < 0 ? s : s.substring(0, dot);
  final frac = dot < 0 ? '' : s.substring(dot + 1);
  // فاصل الآلاف فاصلة عادية (,) على السطر — مش الفاصلة العربية اللي بتطلع
  // فوق في الخط. الجزء الرقمي بيتجمع كل ٣ أرقام.
  var out = _groupAr(intPart);
  if (frac.isNotEmpty) out += kDecimalSep + frac;
  // الجزء الرقمي بيتعزل LTR عشان ما يتقلبش جوه سطر عربي. العزل على الرقم
  // بس — «ج.م» والنص اللي حواليه بيفضلوا في اتجاههم.
  return ltrIsolate(toArabicDigits(out));
}

/// Arabic-Indic digits + thousands separator + ج.م.
/// Money on every customer screen is Arabic — same as dates and counts.
///
/// المسافة بين الرقم والوحدة مسافة غير قابلة للكسر: «ج.م» ما بتنزلش سطر
/// تحت المبلغ في أي شاشة.
String formatEgp(num? amount) {
  if (amount == null) return '';
  return '${formatNumberAr(amount.round())}\u00A0ج.م';
}

/// LTR isolate marks so dimension strings like 300x260x60 never reverse.
String ltrIsolate(String text) {
  // متعزولش حاجة متعزولة خلاص: من غير كده العزل بيتكرر جوه بعضه.
  if (text.startsWith('\u2066') && text.endsWith('\u2069')) return text;
  return '\u2066$text\u2069';
}

/// موبايل لاتيني ومجموعات مقروءة: 010 2345 6789 — رقم التليفون استثناء من
/// قاعدة الأرقام العربي-هندية (ADR 004)، ومعزول LTR جوه السطر العربي.
String formatPhoneLatin(String raw) {
  final digits = raw.replaceAll(RegExp('[^0-9]'), '');
  if (digits.isEmpty) return '';
  final String grouped;
  if (digits.length == 11) {
    grouped = '${digits.substring(0, 3)} ${digits.substring(3, 7)} '
        '${digits.substring(7)}';
  } else if (digits.length == 10) {
    grouped = '${digits.substring(0, 3)} ${digits.substring(3, 6)} '
        '${digits.substring(6)}';
  } else {
    grouped = digits;
  }
  return ltrIsolate(grouped);
}

/// موبايل بأرقام عربي ومجموعات مقروءة: ٠١٠ ٢٣٤٥ ٦٧٨٩
String formatPhoneAr(String raw) {
  final digits = raw.replaceAll(RegExp('[^0-9]'), '');
  final String grouped;
  if (digits.length == 11) {
    grouped = '${digits.substring(0, 3)} ${digits.substring(3, 7)} '
        '${digits.substring(7)}';
  } else if (digits.length == 10) {
    grouped = '${digits.substring(0, 3)} ${digits.substring(3, 6)} '
        '${digits.substring(6)}';
  } else {
    grouped = digits;
  }
  return toArabicDigits(grouped);
}

/// Arabic-Indic digits. Every number the customer reads goes through this.
///
/// الأرقام بس هي اللي بتتحول: الإشارة والنقطة العشرية والفاصلة بتفضل زي ما
/// هي، عشان `-٥` و`٢.٥` ما يطلعوش `٠٥` و`٢٠٥`.
String arDigits(Object n) => toArabicDigits(n.toString());

// ── English ────────────────────────────────────────────────────────────────
// نفس القواعد بالإنجليزي: أرقام لاتينية، شهور بالإنجليزي، و«EGP» بدل «ج.م».
// كل دوال العربي فوق زي ما هي بالحرف — الترجمة بتضيف، مش بتغيّر.

const List<String> _monthsEn = <String>[
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// 2026-12-07 -> «7 December 2026»
String formatDateEn(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  return '${d.day} ${_monthsEn[d.month - 1]} ${d.year}';
}

/// ISO -> «3:40 PM»
String formatTimeEn(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

String _agoEn(int n, String unit) =>
    n == 1 ? '1 $unit ago' : '$n ${unit}s ago';

/// «now» / «3 hours ago» / «yesterday» / «4 days ago» / التاريخ بعد أسبوع.
String formatSinceEn(String? iso) {
  final then = DateTime.tryParse(iso ?? '')?.toLocal();
  if (then == null) return '';
  final diff = DateTime.now().difference(then);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inHours < 1) return _agoEn(diff.inMinutes, 'minute');
  if (diff.inHours < 24) return _agoEn(diff.inHours, 'hour');
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) return _agoEn(diff.inDays, 'day');
  return formatDateEn(iso);
}

/// 62000 -> «62,000»، 2.5 -> «2.5»
String formatNumberEn(num? n, {int decimals = 0}) {
  if (n == null) return '—';
  final s = n.toStringAsFixed(decimals);
  final dot = s.indexOf('.');
  final intPart = dot < 0 ? s : s.substring(0, dot);
  final frac = dot < 0 ? '' : s.substring(dot + 1);
  final out = _groupAr(intPart);
  return frac.isEmpty ? out : '$out.$frac';
}

String formatCountEn(num? n) => n == null ? '' : '$n';

/// «EGP 1,200» — نفس المسافة غير القابلة للكسر بتاعة العربي.
String formatEgpEn(num? amount) {
  if (amount == null) return '';
  return 'EGP\u00A0${formatNumberEn(amount.round())}';
}

/// Formats for one language. Add a language by adding a branch here and its
/// month/digit rules below — no screen changes.
enum AppLanguage { ar, en }

AppLanguage appLanguageOf(String? languageCode) =>
    (languageCode ?? 'ar').toLowerCase().startsWith('en')
        ? AppLanguage.en
        : AppLanguage.ar;

/// مجموعة الفورمات للغة واحدة. الشاشة بتعملها مرة واحدة من اللغة الحالية
/// وبتعدّي عليها، عشان شاشة إنجليزي ما تسقطش على أرقام عربي بالغلط.
/// فيه حروف عربي؟ بنستخدمها عشان نعرف النص اللي جاي من الداتابيز عربي
/// ولا إنجليزي، قبل ما يتطبع على ورقة العميل الأجنبي.
bool hasArabicLetters(String text) => RegExp(r'[\u0600-\u06FF]').hasMatch(text);

class AppFormats {
  const AppFormats._(this.language);

  /// الفورمات اللي تخص كود لغة زي 'ar' أو 'en' أو 'fr'.
  factory AppFormats.of(String? languageCode) =>
      AppFormats._(appLanguageOf(languageCode));

  final AppLanguage language;

  bool get isArabic => language == AppLanguage.ar;

  String date(String? iso) =>
      isArabic ? formatDateAr(iso) : formatDateEn(iso);
  String time(String? iso) =>
      isArabic ? formatTimeAr(iso) : formatTimeEn(iso);
  String since(String? iso) =>
      isArabic ? formatSinceAr(iso) : formatSinceEn(iso);
  String count(num? n) => isArabic ? formatCountAr(n) : formatCountEn(n);
  String number(num? n, {int decimals = 0}) => isArabic
      ? formatNumberAr(n, decimals: decimals)
      : formatNumberEn(n, decimals: decimals);
  String egp(num? amount) => isArabic ? formatEgp(amount) : formatEgpEn(amount);
  String phone(String raw) =>
      isArabic ? formatPhoneAr(raw) : formatPhoneLatin(raw);
  String digits(Object n) => isArabic ? arDigits(n) : '$n';

  /// مقاس بالسنتيمتر: الصحيح من غير كسر، واللي فيه كسر بكسر واحد.
  /// العربي هنا زي ما كان بالحرف (نفس digits على نفس النص).
  String measure(num? v) {
    if (v == null) return '—';
    // الصحيح بيتكتب من غير «.٠» في اللغتين، واللي فيه كسر بيطلع بكسر واحد.
    return digits(v == v.roundToDouble() ? '${v.round()}' : '$v');
  }

  /// نص جاهز فيه أرقام عربي-هندية: في الإنجليزي بيتحوّل لأرقام لاتينية،
  /// وفي العربي بيفضل زي ما هو بالحرف.
  String latinDigits(String text) => isArabic ? text : _toLatinDigits(text);

  /// نسبة بلغة الواجهة: «٪٤٠» في العربي و«40%» في الإنجليزي.
  String percent(num? n) => n == null
      ? ''
      : (isArabic ? ltrIsolate('٪${arDigits('${n.round()}')}') : '${n.round()}%');

  /// اسم الشهر بلغة الواجهة: «ديسمبر» / «December».
  String monthName(int m) {
    const ar = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    const en = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final i = (m - 1).clamp(0, 11);
    return isArabic ? ar[i] : en[i];
  }

  /// تاريخ ووقت كقطعة واحدة مابتتقسمش («٣٠ ديسمبر ٢٠٢٦، ١٠:٠٠ ص»).
  ///
  /// المسافات جوه القطعة غير قابلة للكسر، فالسطر مابيقفش بين اليوم والشهر ولا
  /// بين الوقت و«ص/م» — مفيش حرف بيفضل لوحده في سطر.
  String dateTime(String? day, String? clock) {
    String solid(String v) => v.replaceAll(' ', '\u00A0');
    final datePart = day == null ? '' : solid(date(day));
    final time = clock == null || clock.trim().isEmpty
        ? ''
        : solid(this.time('${day ?? '2000-01-01'}T${clock.trim()}'));
    if (time.isEmpty) return datePart;
    return datePart.isEmpty
        ? time
        : '$datePart${isArabic ? '،' : ','}\u00A0$time';
  }

  /// أرقام بفواصل في الإنجليزي، وبالأرقام العربية من غير فواصل في العربي —
  /// زي سطر الميزانية اللي كان من الأول.
  String groupedDigits(num? n) =>
      isArabic ? arDigits(n ?? 0) : formatNumberEn(n);
}

const String _arNumerals = '٠١٢٣٤٥٦٧٨٩';
const String _latinNumerals = '0123456789';

/// عربي-هندي ← لاتيني، من غير أي تغيير تاني في النص.
String _toLatinDigits(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    final c = String.fromCharCode(rune);
    final i = _arNumerals.indexOf(c);
    out.write(i == -1 ? c : _latinNumerals[i]);
  }
  return out.toString();
}
