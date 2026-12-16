// اختبار الرحلة: بيمشي الطلب في الوضعين ويتأكد من الترتيب والعدد
// إن كل أوضة إجاباتها في مكانها. الاختبار ده بيقع قبل ما العميل يشوف العيب.
//
// شغّله بـ: flutter test test/journey/journey_plan_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/request/full_furnishing_journey.dart';
import 'package:omran/presentation/features/request/journey_steps.dart';

void main() {
  group('طلب أوضة واحدة: عشر خطوات بالترتيب المعتمد', () {
    const plan = JourneyPlan(mode: OrderJourneyMode.single, roomCount: 1);

    test('أسماء الخطوات وترتيبها', () {
      expect(plan.stops.map((s) => s.label).toList(), <String>[
        'التصميم',
        'ملاحظاتك',
        'المكان',
        'الأوضة',
        'الأسئلة',
        'المقاسات',
        'الملاحظات',
        'الأولويات والميزانية',
        'ملاحظاتك وموعدك',
        'المراجعة',
      ]);
      expect(plan.bar.total, 10);
    });

    test('كل شاشة بتلاقي رقمها', () {
      expect(plan.stepOf(JourneyPlan.designKey), 1);
      expect(plan.stepOf(JourneyPlan.photoNotesKey), 2);
      expect(plan.stepOf(JourneyPlan.placeKey), 3);
      expect(plan.stepOf(JourneyPlan.roomsKey), 4);
      expect(plan.stepOf(JourneyPlan.questionsKey), 5);
      expect(plan.stepOf(JourneyPlan.sizeKey), 6);
      expect(plan.stepOf(JourneyPlan.roomNotesKey), 7);
      expect(plan.stepOf(JourneyPlan.budgetKey), 8);
      expect(plan.stepOf(JourneyPlan.visitKey), 9);
      expect(plan.stepOf(JourneyPlan.reviewKey), 10);
    });

    test('الميزانية والمراجعة مش خطوات أوضة', () {
      expect(plan.stops[7].isRoom, isFalse);
      expect(plan.stops[9].isRoom, isFalse);
      expect(plan.bar.nameAt(8), 'الأولويات والميزانية');
      expect(plan.bar.subtitle(8), contains('الأولويات والميزانية'));
    });

    test('آخر خطوة مالهاش اللي بعدها', () {
      expect(plan.nextOf(JourneyPlan.reviewKey), isNull);
      expect(plan.nextOf(JourneyPlan.roomsKey)!.key, JourneyPlan.questionsKey);
    });
  });

  group('فرش أثاث كامل: شريط واحد على الطلب كله', () {
    const plan = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 3);

    test('العدد = الأوض + ٥ لكل أوضة + التلات خطوات الأخيرة', () {
      expect(plan.bar.total, 1 + 3 * 5 + 3);
      expect(plan.stops.first.key, JourneyPlan.roomsKey);
      expect(plan.stops.last.key, JourneyPlan.reviewKey);
    });

    test('الشريط بيمشي للأمام ومش بيرجع لأول أوضة', () {
      expect(plan.stepOf(JourneyPlan.designKey, room: 0), 2);
      expect(plan.stepOf(JourneyPlan.roomNotesKey, room: 0), 6);
      expect(plan.stepOf(JourneyPlan.designKey, room: 1), 7);
      expect(plan.stepOf(JourneyPlan.roomNotesKey, room: 1), 11);
      expect(plan.stepOf(JourneyPlan.designKey, room: 2), 12);
      expect(plan.stepOf(JourneyPlan.budgetKey), 17);
      expect(plan.stepOf(JourneyPlan.visitKey), 18);
      expect(plan.stepOf(JourneyPlan.reviewKey), 19);
      // كل خطوة بعد اللي قبلها — مفيش رجوع لورا في نفس الطلب.
      var last = 0;
      for (var r = 0; r < 3; r++) {
        for (final key in JourneyPlan.roomStepKeys) {
          final step = plan.stepOf(key, room: r);
          expect(step, greaterThan(last));
          last = step;
        }
      }
    });

    test('أوضة واحدة في وضع الفرش = تسع خطوات', () {
      const one = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 1);
      expect(one.bar.total, 9);
    });

    test('عدد أوض صفر بيتعامل كأوضة واحدة', () {
      const none = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 0);
      expect(none.rooms, 1);
      expect(none.bar.total, 9);
    });
  });

  group('الرجوع لمسودة من حيث ما وقفت', () {
    Map<String, dynamic> req(List<Map<String, dynamic>> rooms,
            {List<String>? priorities, String? band, String? notes}) =>
        <String, dynamic>{
          'id': 'r1',
          'journey_mode': 'full',
          'rooms': rooms,
          'priorities': priorities ?? <String>[],
          'budget_band': band,
          'notes': notes,
        };

    test('من غير أوض: نرجع لأول صورة', () {
      expect(resumeLeafFor(req(const [])), 'room/0/camera');
    });

    test('أوضة ناقصة مقاسات: نرجع لأسئلتها', () {
      final leaf = resumeLeafFor(req(const [
        <String, dynamic>{'room_key': 'kitchen', 'fields': <String, dynamic>{}, 'notes': ''},
      ]));
      expect(leaf, 'room/0/questions');
    });

    test('أول أوضة ناقصة هي اللي بنرجع لها', () {
      final leaf = resumeLeafFor(req(const [
        <String, dynamic>{'room_key': 'kitchen', 'fields': <String, dynamic>{'a': 1}, 'notes': 'ن'},
        <String, dynamic>{'room_key': 'bedroom', 'fields': <String, dynamic>{}, 'notes': ''},
      ]));
      expect(leaf, 'room/1/questions');
    });

    test('كل الأوض كاملة: الأولويات والميزانية', () {
      final leaf = resumeLeafFor(req(const [
        <String, dynamic>{'room_key': 'kitchen', 'fields': <String, dynamic>{'a': 1}, 'notes': 'ن'},
      ]));
      expect(leaf, 'budget');
    });

    test('بعد الأولويات: الملاحظات والموعد', () {
      final leaf = resumeLeafFor(req(
        const [
          <String, dynamic>{'room_key': 'kitchen', 'fields': <String, dynamic>{'a': 1}, 'notes': 'ن'},
        ],
        priorities: const <String>['أعلى جودة'],
        band: 'medium',
      ));
      expect(leaf, 'notes');
    });

    test('بعد الملاحظات: المراجعة، والمسار كامل', () {
      final request = req(
        const [
          <String, dynamic>{'room_key': 'kitchen', 'fields': <String, dynamic>{'a': 1}, 'notes': 'ن'},
        ],
        priorities: const <String>['أعلى جودة'],
        band: 'medium',
        notes: 'ملاحظة',
      );
      expect(resumeLeafFor(request), 'review');
      expect(resumeRouteFor(request), '/request/r1/review');
    });
  });

  group('إجابات كل أوضة بتفضل في أوضتها', () {
    const picked = <PickedRoom>[
      PickedRoom(roomKey: 'kitchen', categoryId: 'c1', nameAr: 'المطبخ'),
      PickedRoom(roomKey: 'bedroom', categoryId: 'c2', nameAr: 'أوضة نوم'),
    ];

    test('الرجوع للاختيار مش بيخلط إجابات الأوض', () {
      final previous = <Map<String, dynamic>>[
        <String, dynamic>{
          'room_key': 'bedroom',
          'name_ar': 'أوضة نوم',
          'fields': <String, dynamic>{'room_length': 400},
          'notes': 'نوتة أوضة النوم',
        },
        <String, dynamic>{
          'room_key': 'kitchen',
          'name_ar': 'المطبخ',
          'fields': <String, dynamic>{},
          'notes': '',
        },
      ];
      final rooms = roomsFor(picked, previous);
      expect(rooms.length, 2);
      // الترتيب بتاع العميل هو اللي بيتحفظ، والإجابات بتتبع مفتاح الأوضة.
      expect(rooms[0]['name_ar'], 'المطبخ');
      expect(rooms[0]['notes'], '');
      expect(rooms[1]['name_ar'], 'أوضة نوم');
      expect(rooms[1]['notes'], 'نوتة أوضة النوم');
      expect((rooms[1]['fields'] as Map)['room_length'], 400);
    });

    test('أوضة جديدة بتدخل فاضية ومش بتاخد إجابات غيرها', () {
      final rooms = roomsFor(picked, const <Map<String, dynamic>>[]);
      expect(rooms.length, 2);
      expect(rooms[0]['notes'], '');
      expect(rooms[1]['fields'], isEmpty);
    });
  });
}
