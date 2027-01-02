// إجابات الرحلة: الشكل اللي `get_request_answers` بترجعه.
//
// الاختبار بيثبت تلات حاجات الشاشة والورقة بيعتمدوا عليها: كل الاختيارات
// بترجع (مش المختار بس)، المختار معلَّم صح، والسؤال اللي لسه من غير إجابة
// بيتعرف عليه.

import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models/journey_answer.dart';

Map<String, dynamic> _row({
  required String key,
  String scope = 'room',
  String type = 'single',
  String labelAr = 'الطراز',
  String labelEn = 'Style',
  String? roomId = 'r-1',
  String? roomName = 'المطبخ',
  List<String> optionKeys = const <String>[],
  List<Map<String, dynamic>> options = const <Map<String, dynamic>>[],
  num? valueNumber,
  String? valueText,
  String source = 'journey',
  int sort = 50,
}) =>
    <String, dynamic>{
      'question_key': key,
      'scope': scope,
      'type': type,
      'label_ar': labelAr,
      'label_en': labelEn,
      'room_id': roomId,
      'room_key': roomId == null ? null : 'kitchen',
      'room_name_ar': roomName,
      'option_keys': optionKeys,
      'options': options,
      'value_number': valueNumber,
      'value_text': valueText,
      'source': source,
      'sort': sort,
    };

Map<String, dynamic> _opt(String key, String ar, String en, bool chosen) =>
    <String, dynamic>{
      'key': key,
      'label_ar': ar,
      'label_en': en,
      'chosen': chosen,
    };

void main() {
  group('سؤال واحد', () {
    test('كل الاختيارات بترجع والمختار معلَّم', () {
      final a = JourneyAnswer.fromJson(_row(
        key: 'room.style',
        optionKeys: const <String>['modern'],
        options: <Map<String, dynamic>>[
          _opt('modern', 'مودرن', 'Modern', true),
          _opt('classic', 'كلاسيك', 'Classic', false),
          _opt('unsure', 'مش متأكد', 'Not sure', false),
        ],
      ));

      expect(a.options.length, 3);
      expect(a.chosen.map((o) => o.key), <String>['modern']);
      expect(a.chosen.single.label(true), 'مودرن');
      expect(a.chosen.single.label(false), 'Modern');
      expect(a.answered, isTrue);
      expect(a.isMultiple, isFalse);
    });

    test('اختيار متعدد: المختار كله وترتيبه زي السؤال', () {
      final a = JourneyAnswer.fromJson(_row(
        key: 'room.needs',
        type: 'multiple',
        optionKeys: const <String>['island', 'extra_storage'],
        options: <Map<String, dynamic>>[
          _opt('island', 'جزيرة وسطية', 'Kitchen island', true),
          _opt('bar', 'بار', 'Bar', false),
          _opt('extra_storage', 'تخزين إضافي', 'Extra storage', true),
        ],
      ));

      expect(a.isMultiple, isTrue);
      expect(a.chosen.map((o) => o.key), <String>['island', 'extra_storage']);
    });

    test('سؤال رقمي: الرقم هو الإجابة', () {
      final a = JourneyAnswer.fromJson(_row(
        key: 'room.chairs',
        type: 'number',
        labelAr: 'عدد الكراسي',
        labelEn: 'Number of chairs',
        valueNumber: 8,
      ));

      expect(a.isNumeric, isTrue);
      expect(a.valueNumber, 8);
      expect(a.answered, isTrue);
    });

    test('سؤال من غير إجابة بيتعرف عليه', () {
      final a = JourneyAnswer.fromJson(_row(
        key: 'room.doors',
        options: <Map<String, dynamic>>[
          _opt('sliding', 'سحاب جرار', 'Sliding', false),
          _opt('hinged', 'مفصلي', 'Hinged', false),
        ],
      ));

      expect(a.answered, isFalse);
      expect(a.chosen, isEmpty);
    });

    test('الاسم بالعربي والإنجليزي، والناقص بيرجع التاني', () {
      final a = JourneyAnswer.fromJson(_row(
        key: 'room.style',
        labelAr: 'الطراز',
        labelEn: '',
      ));
      expect(a.label(true), 'الطراز');
      expect(a.label(false), 'الطراز');
    });
  });

  group('الورقة كلها', () {
    test('أسئلة الطلب بره وأسئلة كل أوضة جوه', () {
      final sheet = JourneyAnswerSheet.fromRows(<Map<String, dynamic>>[
        _row(
          key: 'order.priorities',
          scope: 'order',
          type: 'multiple',
          roomId: null,
          roomName: null,
          optionKeys: const <String>['quality'],
          options: <Map<String, dynamic>>[
            _opt('quality', 'أعلى جودة', 'Highest quality', true),
          ],
          sort: 10,
        ),
        _row(
          key: 'room.style',
          optionKeys: const <String>['modern'],
          options: <Map<String, dynamic>>[
            _opt('modern', 'مودرن', 'Modern', true),
          ],
        ),
        _row(
          key: 'room.level',
          roomId: 'r-2',
          roomName: 'دريسنج',
          optionKeys: const <String>['premium'],
          options: <Map<String, dynamic>>[
            _opt('premium', 'فاخر', 'Premium', true),
          ],
          sort: 60,
        ),
      ]);

      expect(sheet.orderAnswers.length, 1);
      expect(sheet.rooms.length, 2);
      expect(sheet.rooms.first.roomNameAr, 'المطبخ');
      expect(sheet.rooms.first.byKey('room.style')?.chosen.single.key, 'modern');
      expect(sheet.rooms.last.byKey('room.level')?.chosen.single.key, 'premium');
      expect(sheet.unanswered, 0);
    });

    test('اللي من غير إجابة بيتحسب', () {
      final sheet = JourneyAnswerSheet.fromRows(<Map<String, dynamic>>[
        _row(key: 'room.style', optionKeys: const <String>['modern'],
            options: <Map<String, dynamic>>[
              _opt('modern', 'مودرن', 'Modern', true),
            ]),
        _row(key: 'room.doors', sort: 70),
      ]);
      expect(sheet.unanswered, 1);
    });

    test('طلب من غير إجابات لسه', () {
      final sheet = JourneyAnswerSheet.fromRows(const <Map<String, dynamic>>[]);
      expect(sheet.isEmpty, isTrue);
      expect(sheet.unanswered, 0);
    });
  });
}
