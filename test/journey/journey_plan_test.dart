// اختبار الرحلة: ترتيب الخطوات وعددها (٩)، والرجوع للمسودة من حيث وقفت.
// الاختبار ده بيقع قبل ما العميل يشوف العيب.
//
// شغّله بـ: flutter test test/journey/journey_plan_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/new_request/room_journey.dart';
import 'package:omran/presentation/features/new_request/journey_steps.dart';

/// أسماء خطوات الأوضة الستة، نفس الأسماء في الوضعين.
const _roomLabels = <String>[
  'الصور والمكان',
  'ملاحظات الصور',
  'الطراز والخامات',
  'الاستخدام والأجهزة',
  'المقاسات',
  'الملاحظات',
];

/// الخطوات التلاتة اللي على الطلب كله.
const _projectLabels = <String>[
  'الأولويات والميزانية',
  'المراجعة',
];

void main() {
  group('الرحلة: تسع خطوات بالترتيب المعتمد', () {
    const plan = JourneyPlan();

    test('أسماء الخطوات وترتيبها', () {
      expect(JourneyPlan.stops.map((s) => s.label).toList(), <String>[
        'اختيار النوع',
        'الصور والمكان',
        'ملاحظات الصور',
        'الطراز والخامات',
        'الاستخدام والأجهزة',
        'المقاسات',
        'الأولويات والميزانية',
        'الملاحظات',
        'المراجعة',
      ]);
      expect(plan.bar.total, 9);
    });

    test('كل شاشة بتلاقي رقمها', () {
      expect(plan.stepOf(JourneyPlan.roomsKey), 1);
      expect(plan.stepOf(JourneyPlan.photosPlaceKey), 2);
      expect(plan.stepOf(JourneyPlan.photoNotesKey), 3);
      expect(plan.stepOf(JourneyPlan.finishKey), 4);
      expect(plan.stepOf(JourneyPlan.usageKey), 5);
      expect(plan.stepOf(JourneyPlan.sizeKey), 6);
      expect(plan.stepOf(JourneyPlan.budgetKey), 7);
      expect(plan.stepOf(JourneyPlan.roomNotesKey), 8);
      expect(plan.stepOf(JourneyPlan.reviewKey), 9);
    });

    test('الكاميرا بتيجي بعد اختيار الأوضة على طول', () {
      expect(JourneyPlan.stops.first.key, JourneyPlan.roomsKey);
      expect(plan.nextOf(JourneyPlan.roomsKey)!.key, JourneyPlan.photosPlaceKey);
      expect(plan.stepOf(JourneyPlan.photosPlaceKey), 2);
    });

    test('ملاحظات الصور خطوة في الأوضة الواحدة، مش خطوة على الطلب', () {
      final stop = JourneyPlan.stops[2];
      expect(stop.key, JourneyPlan.photoNotesKey);
      expect(stop.phase, JourneyPhase.room);
      expect(stop.roomIndex, 0);
      expect(stop.roomStep, 2);
    });

    test('الميزانية والمراجعة مش خطوات أوضة، والملاحظات بينهم', () {
      // الميزانية قبل الملاحظات: ٧ ميزانية، ٨ ملاحظات، ٩ مراجعة.
      expect(JourneyPlan.stops[6].isRoom, isFalse);
      expect(JourneyPlan.stops[7].key, JourneyPlan.roomNotesKey);
      expect(JourneyPlan.stops[8].isRoom, isFalse);
      expect(plan.bar.nameAt(7), 'الأولويات والميزانية');
      expect(plan.bar.subtitle(7), contains('الأولويات والميزانية'));
    });

    test('ترتيب الخطوات: أسئلة، مقاسات، ميزانية، ملاحظات، مراجعة', () {
      expect(plan.nextOf(JourneyPlan.photoNotesKey)!.key, JourneyPlan.finishKey);
      expect(plan.nextOf(JourneyPlan.finishKey)!.key, JourneyPlan.usageKey);
      expect(plan.nextOf(JourneyPlan.usageKey)!.key, JourneyPlan.sizeKey);
      expect(plan.nextOf(JourneyPlan.sizeKey)!.key, JourneyPlan.budgetKey);
      expect(plan.nextOf(JourneyPlan.budgetKey)!.key, JourneyPlan.roomNotesKey);
      expect(plan.nextOf(JourneyPlan.roomNotesKey)!.key, JourneyPlan.reviewKey);
      expect(plan.nextOf(JourneyPlan.reviewKey), isNull);
    });

    test('أسماء خطوات الأوضة والخطوات الأخيرة', () {
      final roomLabels = <String>[
        for (final s in JourneyPlan.stops)
          if (s.isRoom) s.label,
      ];
      final projectLabels = <String>[
        for (final s in JourneyPlan.stops)
          if (!s.isRoom && s.phase == JourneyPhase.project) s.label,
      ];
      expect(roomLabels, _roomLabels);
      expect(projectLabels, _projectLabels);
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
          'place_ready': place == null ? null : 'ready',
          'needs': answered ? <String>['جزيرة وسطية'] : <String>[],
          'style': answered ? 'مودرن' : null,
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

    test('صور من غير مكان: نرجع لنفس صفحة الصور والمكان', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(place: null, answered: false, fields: const <String, dynamic>{}),
      ]));
      expect(leaf, 'room/0/camera');
    });

    test('صور ومكان من غير أسئلة: نرجع لأسئلة الطراز والخامات', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(answered: false, fields: const <String, dynamic>{}),
      ]));
      expect(leaf, 'room/0/finish');
    });

    test('أسئلة من غير احتياجات: نرجع لخطوة الاستخدام والأجهزة', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        <String, dynamic>{
          'room_key': 'kitchen',
          'photo_ids': <String>['p1'],
          'place_photo_id': 'p2',
          'place_ready': 'ready',
          'style': 'مودرن',
          'needs': <String>[],
          'fields': <String, dynamic>{'wall_1': 320},
          'notes': '',
        },
      ]));
      expect(leaf, 'room/0/usage');
    });

    test('أسئلة من غير مقاسات: نرجع للمقاسات', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[
        room(fields: const <String, dynamic>{}),
      ]));
      expect(leaf, 'room/0/size');
    });

    test('مقاسات من غير أولويات: نرجع للأولويات والميزانية', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[room(notes: '')]));
      expect(leaf, 'budget');
    });

    test('بعد الأولويات من غير ملاحظات: نرجع لملاحظات الأوضة', () {
      final leaf = resumeLeafFor(req(
        <Map<String, dynamic>>[room(notes: '')],
        priorities: const <String>['أعلى جودة'],
        band: 'medium',
      ));
      expect(leaf, 'room/0/notes');
    });

    test('الرجوع دايماً على أوضة ٠، حتى لو الطلب القديم فيه أكتر من أوضة', () {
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
      expect(leaf, 'budget');
    });

    test('كل الأوض كاملة: الأولويات والميزانية', () {
      final leaf = resumeLeafFor(req(<Map<String, dynamic>>[room()]));
      expect(leaf, 'budget');
    });

    test('بعد الأولويات: المراجعة على طول', () {
      final leaf = resumeLeafFor(req(
        <Map<String, dynamic>>[room()],
        priorities: const <String>['أعلى جودة'],
        band: 'medium',
      ));
      expect(leaf, 'review');
    });

    test('المراجعة والمسار كامل', () {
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
