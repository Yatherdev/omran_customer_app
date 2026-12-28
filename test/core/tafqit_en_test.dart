import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/tafqit.dart';

void main() {
  test('الإنجليزي: الآلاف والملايين والمفرد', () {
    expect(tafqitEgpEn(12000), 'Twelve thousand Egyptian pounds only');
    expect(tafqitEgpEn(48200), 'Forty-eight thousand two hundred Egyptian pounds only');
    expect(tafqitEgpEn(1), 'One Egyptian pound only');
    expect(tafqitEgpEn(1000000), 'One million Egyptian pounds only');
    expect(tafqitEgpEn(126500), 'One hundred and twenty-six thousand five hundred Egyptian pounds only');
  });
}
