// الأرقام الجاية من السيرفر ممكن تكون String (Postgres numeric في RPC)،
// فلازم كل قراءة تعدّي على مسار واحد متسامح بدل cast مباشر.
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/core/json_num.dart';

void main() {
  test('asNum بيقبل رقم ونص رقمي ونص عربي وفاضي', () {
    expect(asNum(12), 12);
    expect(asNum(12.5), 12.5);
    expect(asNum('12'), 12);
    expect(asNum(' 12.5 '), 12.5);
    expect(asNum('1,250'), 1250);
    expect(asNum('١٢'), 12);
    expect(asNum('٣٠'), 30);
    expect(asNum('١٢٫٥'), 12.5);
    expect(asNum(''), isNull);
    expect(asNum('   '), isNull);
    expect(asNum(null), isNull);
    expect(asNum('مش رقم'), isNull);
    expect(asNum(true), 1);
  });

  test('asInt و asDouble بيرجعوا القيمة الافتراضية بدل ما يوقعوا', () {
    expect(asInt('30'), 30);
    expect(asInt('30.6'), 31);
    expect(asInt('غير رقم', 7), 7);
    expect(asInt(null), 0);
    expect(asDouble('1500.50'), 1500.5);
    expect(asDouble('', 2.5), 2.5);
    expect(asDouble(null), 0);
    expect(asIntOrNull('6'), 6);
    expect(asIntOrNull('x'), isNull);
    expect(asDoubleOrNull('12.25'), 12.25);
    expect(asDoubleOrNull(''), isNull);
  });

  test('asPercent بتحبس النسبة بين صفر ومية', () {
    expect(asPercent('45'), 45);
    expect(asPercent('140'), 100);
    expect(asPercent('-3'), 0);
    expect(asPercent(null, 12), 12);
  });

  test('numText بيعرض رقم مقروء أو شرطة لو القيمة ناقصة', () {
    expect(numText('12'), '12');
    expect(numText(12.5), '12.5');
    expect(numText(null), '—');
    expect(numText('', fallback: 'غير محدد'), 'غير محدد');
  });
}
