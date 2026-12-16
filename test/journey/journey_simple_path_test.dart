// «أخرى»: الكارت بيوعد بـ«صورة وملاحظات»، والاختبار بيتأكد إن الرحلة بقت
// تلات خطوات بالترتيب ده — مش عشر خطوات — وإن الرجوع لمسودة «أخرى» بيمشي
// على نفس المسار القصير.
//
// شغّله بـ: flutter test test/journey/journey_simple_path_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/request/full_furnishing_journey.dart';
import 'package:omran/presentation/features/request/journey_steps.dart';

Map<String, dynamic> requestWithRooms(List<Map<String, dynamic>> rooms) =>
    <String, dynamic>{'id': 'req-1', 'rooms': rooms};

void main() {
  group('مسار «أخرى» القصير', () {
    const plan = JourneyPlan(
      mode: OrderJourneyMode.single,
      roomCount: 1,
      simple: true,
    );

    test('تلات خطوات: الصور، ملاحظاتك، المراجعة', () {
      expect(plan.stops.map((s) => s.label).toList(), <String>[
        'الصور',
        'ملاحظاتك',
        'المراجعة',
      ]);
      expect(plan.bar.total, 3);
    });

    test('كل شاشة بتلاقي رقمها الصح على الشريط', () {
      expect(plan.stepOf(JourneyPlan.designKey), 1);
      expect(plan.stepOf(JourneyPlan.roomNotesKey), 2);
      expect(plan.stepOf(JourneyPlan.reviewKey), 3);
      expect(plan.bar.subtitle(2), contains('ملاحظاتك'));
      expect(plan.bar.subtitle(3), contains('المراجعة'));
    });

    test('بعد الصور على طول الملاحظات', () {
      expect(plan.nextOf(JourneyPlan.designKey)!.key, JourneyPlan.roomNotesKey);
      expect(plan.nextOf(JourneyPlan.roomNotesKey)!.key, JourneyPlan.reviewKey);
      expect(plan.nextOf(JourneyPlan.reviewKey), isNull);
    });

    test('المكان والأسئلة والمقاسات والميزانية مش في المسار', () {
      final keys = plan.stops.map((s) => s.key).toList();
      expect(keys.contains(JourneyPlan.placeKey), isFalse);
      expect(keys.contains(JourneyPlan.questionsKey), isFalse);
      expect(keys.contains(JourneyPlan.sizeKey), isFalse);
      expect(keys.contains(JourneyPlan.budgetKey), isFalse);
      expect(keys.contains(JourneyPlan.photoNotesKey), isFalse);
    });
  });

  group('الطلب العادي زي ما هو', () {
    test('المفرد عشرة خطوات، ومش simple', () {
      const plan = JourneyPlan(mode: OrderJourneyMode.single, roomCount: 1);
      expect(plan.simple, isFalse);
      expect(plan.bar.total, 10);
      expect(plan.stops.first.key, JourneyPlan.roomsKey);
    });

    test('الفرش الكامل ١ + ٦×الأوض + ٣', () {
      const plan = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 3);
      expect(plan.simple, isFalse);
      expect(plan.bar.total, 1 + 6 * 3 + 3);
    });
  });

  group('isSimpleRequest', () {
    test('أوضة واحدة اسمها أخرى', () {
      expect(
        isSimpleRequest(requestWithRooms(<Map<String, dynamic>>[
          {'name_ar': 'أخرى'},
        ])),
        isTrue,
      );
    });

    test('أوضة واحدة اسمها المطبخ مش simple', () {
      expect(
        isSimpleRequest(requestWithRooms(<Map<String, dynamic>>[
          {'name_ar': 'المطبخ'},
        ])),
        isFalse,
      );
    });

    test('أكثر من أوضة مش simple حتى لو فيها أخرى', () {
      expect(
        isSimpleRequest(requestWithRooms(<Map<String, dynamic>>[
          {'name_ar': 'المطبخ'},
          {'name_ar': 'أخرى'},
        ])),
        isFalse,
      );
    });

    test('مفيش أوض = مش simple', () {
      expect(isSimpleRequest(requestWithRooms(const [])), isFalse);
      expect(isSimpleRequest(null), isFalse);
    });
  });

  group('الرجوع لمسودة أخرى', () {
    test('مفيش صور: الكاميرا', () {
      final request = requestWithRooms(<Map<String, dynamic>>[
        {'name_ar': 'أخرى', 'photo_ids': <String>[], 'notes': ''},
      ]);
      expect(resumeLeafFor(request), 'room/0/camera');
    });

    test('فيه صور ومفيش ملاحظات: الملاحظات', () {
      final request = requestWithRooms(<Map<String, dynamic>>[
        {'name_ar': 'أخرى', 'photo_ids': <String>['p1'], 'notes': '  '},
      ]);
      expect(resumeLeafFor(request), 'room/0/notes');
    });

    test('فيه صور وملاحظات: المراجعة', () {
      final request = requestWithRooms(<Map<String, dynamic>>[
        {'name_ar': 'أخرى', 'photo_ids': <String>['p1'], 'notes': 'رف فوق السرير'},
      ]);
      expect(resumeLeafFor(request), 'review');
    });

    test('المطبخ لسه بيمشي على المسار الكامل (المكان)', () {
      final request = requestWithRooms(<Map<String, dynamic>>[
        {'name_ar': 'المطبخ', 'photo_ids': <String>['p1'], 'notes': ''},
      ]);
      expect(resumeLeafFor(request), 'room/0/place');
    });
  });
}
