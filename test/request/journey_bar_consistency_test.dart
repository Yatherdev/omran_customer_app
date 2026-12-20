// شريط الخطوات: رقم واحد وعدد واحد من أول شاشة لآخرها.
//
// كان في قايمة للهيدر وقايمة تانية للرسم، فالشاشة كانت تقول «الخطوة الأولى
// من تلاتة» في الصور و«التاسعة من تسعة» في المراجعة — في نفس الرحلة.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/request/order_steps.dart';
import 'package:omran/presentation/features/request/journey_steps.dart';

void main() {
  test('شريط الطلب المفرد: ٩ خطوات في الهيدر وفي الرسم', () {
    const plan = JourneyPlan(roomCount: 1);

    // الطلب المفرد = اختيار الأوضة + ٦ خطوات الأوضة + الأولويات + المراجعة.
    expect(plan.stops, hasLength(9));
    expect(plan.bar.total, 9);
    expect(plan.segments.total, 9);
    expect(plan.segments.names, plan.bar.names);
  });

  test('كل خطوة: رقمها على الشريط هو رقمها في سطر الهيدر', () {
    const plan = JourneyPlan(roomCount: 1);
    final nine = arCount(plan.bar.total);
    for (var step = 1; step <= plan.stops.length; step++) {
      expect(plan.segmentOf(step), step);
      expect(
        plan.subtitleAt(step),
        'الخطوة ${arOrdinal(step)} من $nine · ${plan.stops[step - 1].label}',
      );
    }
  });

  test('آخر خطوة في الرحلة هي المراجعة، والتاسعة من تسعة', () {
    const plan = JourneyPlan(roomCount: 1);
    final review = plan.stepOf(JourneyPlan.reviewKey);
    expect(review, 9);
    expect(plan.subtitleAt(review), startsWith('الخطوة التاسعة من تسعة'));
  });

  test('قسم «أخرى» بيمشي على مساره القصير من غير أرقام تانية', () {
    const plan = JourneyPlan(roomCount: 1, simple: true);
    expect(plan.bar.total, 3);
    expect(plan.segments.names, plan.bar.names);
    expect(plan.subtitleAt(plan.stepOf(JourneyPlan.reviewKey)),
        startsWith('الخطوة التالتة من تلاتة'));
  });
}
