import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/tafqit.dart';

void main() {
  test('تفقيط الأرقام اللي في التصميم', () {
    expect(tafqitEgp(40000), 'أربعون ألف جنيه مصري لا غير');
    expect(tafqitEgp(100000), 'مائة ألف جنيه مصري لا غير');
    expect(
      tafqitEgp(123456),
      'مائة وثلاثة وعشرون ألفًا وأربعمائة وستة وخمسون جنيه مصري لا غير',
    );
  });

  test('تفقيط الآلاف والملايين والمفرد والمثنى', () {
    expect(tafqitEgp(1000), 'ألف جنيه مصري لا غير');
    expect(tafqitEgp(2000), 'ألفان جنيه مصري لا غير');
    expect(tafqitEgp(5000), 'خمسة آلاف جنيه مصري لا غير');
    expect(tafqitEgp(11000), 'أحد عشر ألف جنيه مصري لا غير');
    expect(tafqitEgp(1000000), 'مليون جنيه مصري لا غير');
    expect(tafqitEgp(2500000), 'مليونان وخمسمائة ألف جنيه مصري لا غير');
    expect(tafqitEgp(1), 'جنيه مصري واحد لا غير');
    expect(tafqitEgp(2), 'جنيهان مصريان لا غير');
    expect(tafqitEgp(300), 'ثلاثمائة جنيه مصري لا غير');
    expect(tafqitEgp(0), 'صفر جنيه مصري لا غير');
  });
}
