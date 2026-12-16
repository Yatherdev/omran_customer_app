// اختبار الرحلة: بيمشي الطلب في الوضعين ويتأكد من الترتيب والعدد
// وإن كل أوضة إجاباتها في مكانها.
// الاختبار ده بيقع قبل ما العميل يشوف العيب.
//
// شغّله بـ: flutter test test/journey/journey_plan_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/request/full_furnishing_journey.dart';
import 'package:omran/presentation/features/request/journey_steps.dart';

/// أسماء خطوات الأوضة الستة، نفس الأسماء في الوضعين.
const _roomLabels = <String>[
  'الصور',
  'ملاحظات الصور',
  'المكان',
  'الأسئلة',
  'المقاسات',
  'الملاحظات',
];

/// الخطوات التلاتة اللي على الطلب كله.
const _projectLabels = <String>[
  'الأولويات والميزانية',
  'ملاحظاتك',
  'المراجعة',
];

void main() {
  group('طلب مفرد: عشر خطوات بالترتيب المعتمد', () {
    const plan = JourneyPlan(mode: OrderJourneyMode.single, roomCount: 1);

    test('أسماء الخطوات وترتيبها', () {
      expect(plan.stops.map((s) => s.label).toList(), <String>[
        'اختيار الأوضة',
        'الصور',
        'ملاحظات الصور',
        'المكان',
        'الأسئلة',
        'المقاسات',
        'الملاحظات',
        'الأولويات والميزانية',
        'ملاحظاتك',
        'المراجعة',
      ]);
      expect(plan.bar.total, 10);
    });

    test('كل شاشة بتلاقي رقمها', () {
      expect(plan.stepOf(JourneyPlan.roomsKey), 1);
      expect(plan.stepOf(JourneyPlan.designKey), 2);
      expect(plan.stepOf(JourneyPlan.photoNotesKey), 3);
      expect(plan.stepOf(JourneyPlan.placeKey), 4);
      expect(plan.stepOf(JourneyPlan.questionsKey), 5);
      expect(plan.stepOf(JourneyPlan.sizeKey), 6);
      expect(plan.stepOf(JourneyPlan.roomNotesKey), 7);
      expect(plan.stepOf(JourneyPlan.budgetKey), 8);
      expect(plan.stepOf(JourneyPlan.notesKey), 9);
      expect(plan.stepOf(JourneyPlan.reviewKey), 10);
    });

    test('الكاميرا بتيجي بعد اختيار الأوضة على طول', () {
      expect(plan.stops.first.key, JourneyPlan.roomsKey);
      expect(plan.nextOf(JourneyPlan.roomsKey)!.key, JourneyPlan.designKey);
      expect(plan.stepOf(JourneyPlan.designKey), 2);
    });

    test('ملاحظات الصور خطوة في الأوضة الواحدة، مش خطوة على الطلب', () {
      final stop = plan.stops[2];
      expect(stop.key, JourneyPlan.photoNotesKey);
      expect(stop.phase, JourneyPhase.room);
      expect(stop.roomIndex, 0);
      expect(stop.roomStep, 2);
    });

    test('الميزانية والملاحظات والمراجعة مش خطوات أوضة', () {
      expect(plan.stops[7].isRoom, isFalse);
      expect(plan.stops[8].isRoom, isFalse);
      expect(plan.stops[9].isRoom, isFalse);
      expect(plan.bar.nameAt(8), 'الأولويات والميزانية');
      expect(plan.bar.subtitle(8), contains('الأولويات والميزانية'));
    });

    test('اللي بعد ملاحظات الصور هو المكان، واللي بعد المكان هو الأسئلة', () {
      expect(plan.nextOf(JourneyPlan.photoNotesKey)!.key, JourneyPlan.placeKey);
      expect(plan.nextOf(JourneyPlan.placeKey)!.key, JourneyPlan.questionsKey);
      expect(plan.nextOf(JourneyPlan.notesKey)!.key, JourneyPlan.reviewKey);
      expect(plan.nextOf(JourneyPlan.reviewKey), isNull);
    });

    test('نفس أسماء الأوضة والخطوات الأخيرة زي الفرش الكامل', () {
      final roomLabels = <String>[
        for (final s in plan.stops)
          if (s.isRoom) s.label,
      ];
      final projectLabels = <String>[
        for (final s in plan.stops)
          if (!s.isRoom && s.phase == JourneyPhase.project) s.label,
      ];
      expect(roomLabels, _roomLabels);
      expect(projectLabels, _projectLabels);
    });
  });

  group('فرش أثاث كامل: شريط واحد على الطلب كله', () {
    const plan = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 3);

    test('العدد = ١ + ٦ لكل أوضة + ٣', () {
      expect(plan.bar.total, 1 + 3 * 6 + 3);
      expect(plan.stops.first.key, JourneyPlan.roomsKey);
      expect(plan.stops.first.label, 'اختيار الأوض');
      expect(plan.stops.last.key, JourneyPlan.reviewKey);
    });

    test('ست خطوات لكل أوضة بالترتيب، وملاحظات الصور في كل أوضة', () {
      final roomStops = <JourneyStop>[
        for (final s in plan.stops)
          if (s.isRoom) s,
      ];
      expect(roomStops.length, 18);
      for (var r = 0; r < 3; r++) {
        final mine = roomStops.where((s) => s.roomIndex == r).toList();
        expect(mine.map((s) => s.label).toList(), _roomLabels);
        expect(mine.map((s) => s.key).toList(), JourneyPlan.roomStepKeys);
        expect(mine.where((s) => s.key == JourneyPlan.photoNotesKey).length, 1);
        expect(mine.first.roomStep, 1);
        expect(mine.last.roomStep, 6);
      }
    });

    test('الشريط بيمشي للأمام ومش بيرجع لأول أوضة', () {
      expect(plan.stepOf(JourneyPlan.designKey, room: 0), 2);
      expect(plan.stepOf(JourneyPlan.photoNotesKey, room: 0), 3);
      expect(plan.stepOf(JourneyPlan.roomNotesKey, room: 0), 7);
      expect(plan.stepOf(JourneyPlan.designKey, room: 1), 8);
      expect(plan.stepOf(JourneyPlan.photoNotesKey, room: 1), 9);
      expect(plan.stepOf(JourneyPlan.designKey, room: 2), 14);
      expect(plan.stepOf(JourneyPlan.roomNotesKey, room: 2), 19);
      expect(plan.stepOf(JourneyPlan.budgetKey), 20);
      expect(plan.stepOf(JourneyPlan.notesKey), 21);
      expect(plan.stepOf(JourneyPlan.reviewKey), 22);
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

    test('أوضة واحدة في وضع الفرش = المفرد بالحرف', () {
      const one = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 1);
      const single = JourneyPlan(mode: OrderJourneyMode.single, roomCount: 1);
      expect(one.bar.total, 10);
      expect(
        one.stops.map((s) => s.key).toList(),
        single.stops.map((s) => s.key).toList(),
      );
      expect(
        <String>[for (final s in one.stops) if (s.isRoom) s.label],
        _roomLabels,
      );
      expect(
        <String>[
          for (final s in one.stops)
            if (s.phase == JourneyPhase.project) s.label,
        ],
        _projectLabels,
      );
    });

    test('عدد أوض صفر بيتعامل كأوضة واحدة', () {
      const none = JourneyPlan(mode: OrderJourneyMode.full, roomCount: 0);
      expect(none.rooms, 1);
      expect(none.bar.total, 10);
    });

    test('أي عدد أوض بيحترم المعادلة', () {
      for (var n = 1; n <= 6; n++) {
        final plan = JourneyPlan(mode: OrderJourneyMode.full, roomCount: n);
        expect(plan.bar.total, 1 + 6 * n + 3);
      }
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

    /// أوضة في الطلب. answered = العميل عدّى الأسئلة (بيكتب style و level
    /// و needs)، والمقاسات بتكتب fields.
    Map<String, dynamic> room({
      List<String> photos = const <String>['p1'],
      String? place = 'p2',
      bool answered = true,
      Map<String, dynamic> fields = const <String, dynamic>{'room_length': 400},
      String notes = 'ن',
    }) =>
        <String, dynamic>{
          'room_key': 'kitchen',
          'photo_ids': photos,
          'place_photo_id': place,
          'needs': <String>[],
          'style': answered ? 'حديث' : null,
          'level': answered ? 'balanced' : null,
          'fields': fields,
          'notes': notes,
        };

    test('من غير أوض: نرجع لاختيار الأوض', () {
      expect(resumeLeafFor(req(const [])), 'rooms');
      expect(resumeRouteFor(req(const [])), '/request/r1/rooms');
    });

    test('أوضة من غير صور: نرجع للكاميرا', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(photos: const <String>[]),
      ]));
      expect(leaf, 'room/0/camera');
    });

    test('صور من غير مكان ولا أسئلة: نرجع لخطوة المكان', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(place: null, answered: false, fields: const <String, dynamic>{}),
      ]));
      expect(leaf, 'room/0/place');
    });

    test('صور ومكان من غير أسئلة: نرجع للأسئلة', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(answered: false, fields: const <String, dynamic>{}),
      ]));
      expect(leaf, 'room/0/questions');
    });

    test('أسئلة من غير مقاسات: نرجع للمقاسات', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(fields: const <String, dynamic>{}),
      ]));
      expect(leaf, 'room/0/size');
    });

    test('مقاسات من غير ملاحظات: نرجع لملاحظات الأوضة', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[room(notes: '')]));
      expect(leaf, 'room/0/notes');
    });

    test('أول أوضة ناقصة هي اللي بنرجع لها', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(),
        <String, dynamic>{
          'room_key': 'bedroom',
          'photo_ids': <String>[],
          'needs': <String>[],
          'fields': <String, dynamic>{},
          'notes': '',
        },
      ]));
      expect(leaf, 'room/1/camera');
    });

    test('كل الأوض كاملة: الأولويات والميزانية', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[room()]));
      expect(leaf, 'budget');
    });

    test('بعد الأولويات: ملاحظاتك', () {
      final leaf = resumeLeafFor(req(
        <Map<String, dynamic>>[room()],
        priorities: const <String>['أعلى جودة'],
        band: 'medium',
      ));
      expect(leaf, 'notes');
    });

    test('بعد الملاحظات: المراجعة، والمسار كامل', () {
      final request = req(
        <Map<String, dynamic>>[room()],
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
