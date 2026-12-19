// الوقت النسبي تحت الإشعار: صيغة واحدة مفهومة لكل الحالات.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';

void main() {
  String ago(Duration d) =>
      formatSinceAr(DateTime.now().toUtc().subtract(d).toIso8601String());

  test('أقل من دقيقة', () => expect(ago(const Duration(seconds: 20)), 'دلوقتي'));
  test('دقيقة', () => expect(ago(const Duration(minutes: 1)), 'من دقيقة'));
  test('دقيقتين', () => expect(ago(const Duration(minutes: 2)), 'من دقيقتين'));
  test('٥ دقايق', () => expect(ago(const Duration(minutes: 5)), 'من ٥ دقايق'));
  test('٣ ساعات', () => expect(ago(const Duration(hours: 3)), 'من ٣ ساعات'));
  test('امبارح', () => expect(ago(const Duration(hours: 30)), 'امبارح'));
  test('٣ أيام', () => expect(ago(const Duration(days: 3)), 'من ٣ أيام'));

  test('بعد أسبوع بيرجع التاريخ', () {
    final s = ago(const Duration(days: 10));
    expect(s, contains('٢٠٢٦'));
    expect(s, isNot(contains('من ')));
  });

  test('مدخل فاضي', () => expect(formatSinceAr(null), ''));
}
