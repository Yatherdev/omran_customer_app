/// Shared formatters for the order journey. Money stays Western digits;
/// dates, times and counts use Arabic-Indic numerals (spec 3h).
library;

/// Western -> Arabic-Indic digits. Convert at the edge only (auth spec 3h):
/// never inside a widget twice, never on an email, phone or password.
String toArabicDigits(String s) => s.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => String.fromCharCode(m.group(0)!.codeUnitAt(0) - 0x30 + 0x0660),
    );

String _arDigits(String s) => toArabicDigits(s);

/// 2026-12-07 -> «٧ ديسمبر ٢٠٢٦»
String formatDateAr(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  return _arDigits('${d.day} ${months[d.month - 1]} ${d.year}');
}

/// ISO -> «٣:٤٠ م»
String formatTimeAr(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return _arDigits('$h:$m ${d.hour < 12 ? 'ص' : 'م'}');
}

String formatCountAr(num? n) => n == null ? '' : _arDigits('$n');

/// First 6 chars of the request id, uppercased — the human order ref shown
/// in headers (same as request_detail_screen used to compute inline).
String orderRef(String requestId) {
  final raw = requestId.replaceAll('-', '');
  return (raw.length >= 6 ? raw.substring(0, 6) : raw).toUpperCase();
}

/// Arabic-Indic digits + thousands separator + ج.م.
/// Money on every customer screen is Arabic — same as dates and counts.
String formatEgp(num? amount) {
  if (amount == null) return '';
  final s = amount.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '${toArabicDigits(buf.toString())} ج.م';
}

/// LTR isolate marks so dimension strings like 300x260x60 never reverse.
String ltrIsolate(String text) => '⁦${text}⁩';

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
String arDigits(Object n) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((d) => digits[int.tryParse(d) ?? 0]).join();
}
