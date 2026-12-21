// اختبار التنسيق: التاريخ والوقت بتوقيت الجهاز، والأرقام بتتحول عربي من غير
// ما تخرب الإشارة أو النقطة العشرية، والمبلغ بيتكتب بفواصل.
//
// شغّله بـ: flutter test test/core/formatters_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';

void main() {
  test('التاريخ والوقت بيتعرضوا بتوقيت الجهاز مش UTC', () {
    const iso = '2026-12-19T22:30:00Z';
    final local = DateTime.parse(iso).toLocal();

    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    expect(formatTimeAr(iso), contains(arDigits('$hour:${local.minute.toString().padLeft(2, '0')}')));
    expect(formatDateAr(iso), contains(arDigits(local.year)));
    expect(formatDateAr(iso), contains(arDigits(local.day)));
  });

  test('الأرقام بس بتتحول عربي، والإشارة والنقطة بتفضل زي ما هي', () {
    expect(arDigits(12), '١٢');
    expect(arDigits(-5), '-٥');
    expect(arDigits(2.5), '٢.٥');
  });

  test('المبلغ بأرقام عربي وبفواصل، والفاضي بيرجع فاضي', () {
    expect(formatEgp(19280), '\u2066١٩,٢٨٠\u2069\u00A0ج.م');
    expect(formatEgp(500), '\u2066٥٠٠\u2069\u00A0ج.م');
    expect(formatEgp(null), '');
  });

  test('الفواصل العربية هي التنسيق الوحيد في التطبيق', () {
    expect(formatNumberAr(62000), '\u2066٦٢,٠٠٠\u2069');
    expect(formatNumberAr(2.5, decimals: 1), '\u2066٢٫٥\u2069');
    expect(formatNumberAr(null), '—');
    expect(kThousandsSep, ',');
    expect(kDecimalSep, '٫');
  });

  test('التاريخ الفاضي أو الغلط مابيكسرش الشاشة', () {
    expect(formatDateAr(null), '');
    expect(formatDateAr('مش تاريخ'), '');
    expect(formatTimeAr(null), '');
  });
}
