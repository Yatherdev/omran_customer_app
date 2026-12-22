// قراءة الأرقام الجاية من السيرفر من غير ما أي شاشة تقع.
//
// Postgres بيرجّع الأعمدة numeric/bigint/double كـ String في حالات كتير
// (خصوصًا جوّه RPC بيرجّع json)، فأي `x as num?` أو `x as int?` بيتحوّل
// لكراش على الجهاز: type 'String' is not a subtype of type 'num?'.
// المسار الوحيد المسموح لقراءة رقم من رد السيرفر هو الدوال اللي هنا.
/// رقم أو null، سواء جه num أو String (بمسافات أو فاصلة أو أرقام عربية).
num? asNum(Object? v) {
  if (v == null) return null;
  if (v is num) return v;
  if (v is bool) return v ? 1 : 0;
  if (v is String) {
    final cleaned = _cleanDigits(v);
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }
  return null;
}

/// double بقيمة افتراضية معلنة لو القيمة مش رقم.
double asDouble(Object? v, [double fallback = 0]) =>
    asNum(v)?.toDouble() ?? fallback;

/// int بقيمة افتراضية معلنة لو القيمة مش رقم.
int asInt(Object? v, [int fallback = 0]) => asNum(v)?.round() ?? fallback;

double? asDoubleOrNull(Object? v) => asNum(v)?.toDouble();

int? asIntOrNull(Object? v) => asNum(v)?.round();

/// نسبة مئوية آمنة بين 0 و100.
double asPercent(Object? v, [double fallback = 0]) =>
    asDouble(v, fallback).clamp(0, 100).toDouble();

/// بيشيل الفواصل والمسافات ويحوّل الأرقام العربية/الفارسية لاتينية.
String _cleanDigits(String raw) {
  final out = StringBuffer();
  for (final rune in raw.trim().runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      out.writeCharCode(rune - 0x0660 + 0x30); // ٠-٩
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      out.writeCharCode(rune - 0x06F0 + 0x30); // ۰-۹
    } else if (rune == 0x066B) {
      out.writeCharCode(0x2E); // الفاصلة العشرية العربية
    } else if (rune == 0x066C || rune == 0x060C || rune == 0x2C) {
      continue; // فواصل الآلاف
    } else if (rune == 0x20 || rune == 0x00A0) {
      continue; // مسافات
    } else {
      out.writeCharCode(rune);
    }
  }
  return out.toString();
}

/// لصق الحقل الرقمي في PDF أو نص: بيفضل مقروء لو القيمة ناقصة.
String numText(Object? v, {String fallback = '—'}) {
  final n = asNum(v);
  if (n == null) return fallback;
  if (n == n.roundToDouble()) return n.toInt().toString();
  return n.toString();
}
