// كتالوج أسئلة الرحلة في الميجريشن: مفيش سؤال ولا اختيار ناقص.
//
// الشاشة والورقة بيرسموا من الكتالوج ده. أي سؤال من غير اسم عربي/إنجليزي،
// أو اختيار من غير مفتاح أو من غير القيمة القديمة، بيطلع نص فاضي على الورقة
// ومحدش بيلاحظ غير بعد الطباعة — الاختبار بيمنع ده قبل ما يحصل.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const String _migration =
    'supabase/migrations/20270102000001_journey_answers.sql';

/// الميجريشن التاني: تكميل اختيارات الاحتياجات + حفظ أي قيمة مش معروفة كنص.
const String _migration2 =
    'supabase/migrations/20270102000002_journey_needs_options.sql';

/// كل سؤال لازم يكون موجود: أسئلة الطلب كله وأسئلة الأوضة.
const List<String> _requiredQuestions = <String>[
  'order.priorities',
  'order.budget_band',
  'order.budget_min',
  'order.budget_max',
  'room.style',
  'room.level',
  'room.doors',
  'room.storage',
  'room.appliances',
  'room.needs',
  'room.chairs',
  'room.place_ready',
];

void main() {
  final sql = File(_migration).readAsStringSync();
  final sql2 = File(_migration2).readAsStringSync();

  test('كل سؤال مطلوب موجود في الكتالوج', () {
    for (final key in _requiredQuestions) {
      expect(sql.contains("('$key',"), isTrue,
          reason: 'السؤال $key مش موجود في الميجريشن');
    }
  });

  test('كل اختيار له مفتاح واسم عربي وإنجليزي والقيمة القديمة', () {
    // كل jsonb_build_object في الكتالوج = اختيار واحد.
    final chunks = sql.split('jsonb_build_object(');
    var options = 0;
    for (final chunk in chunks.skip(1)) {
      // آخر الاختيارات في الملف مش اختيارات (زي الـchosen في دالة القراءة).
      if (!chunk.contains("'label_ar'") && !chunk.contains("'legacy_ar'")) {
        continue;
      }
      options++;
      for (final field in <String>[
        "'key'",
        "'label_ar'",
        "'label_en'",
        "'legacy_ar'",
      ]) {
        expect(chunk.contains(field), isTrue,
            reason: 'اختيار ناقص فيه $field — ${chunk.substring(0, chunk.length.clamp(0, 80))}');
      }
    }
    expect(options, greaterThanOrEqualTo(30),
        reason: 'عدد الاختيارات أقل من المتوقع — يمكن الكتالوج اتقص');
  });

  test('الميجريشن مسجل في سجل الميجريشنات', () {
    expect(
      sql.contains(
          "values ('20270102000001', '20270102000001_journey_answers'"),
      isTrue,
    );
  });

  test('الجدولين والقراءة موجودين', () {
    expect(sql.contains('create table if not exists public.request_answers'),
        isTrue);
    expect(
        sql.contains(
            'create table if not exists public.journey_question_defs'),
        isTrue);
    expect(sql.contains('function public.get_request_answers'), isTrue);
  });

  test('النقل القديم بيغطي نفس مفاتيح الشاشة', () {
    // الـbackfill لازم يقرا نفس الحقول اللي الكلاينت بيكتبها في requests.rooms.
    for (final field in <String>[
      'style',
      'level',
      'doors',
      'place_ready',
      'needs',
      'storage',
      'appliances',
      'chairs',
    ]) {
      expect(sql.contains("'$field'"), isTrue,
          reason: 'النقل مش قاري الحقل $field');
    }
  });

  group('تكميل الاحتياجات', () {
    test('اختيارات أوضة النوم والدريسنج موجودة بنطاقها', () {
      for (final key in <String>[
        'lighting_finish',
        'dressing_storage',
        'door_style',
      ]) {
        expect(sql2.contains("'key','$key'"), isTrue,
            reason: 'الاختيار $key مش موجود');
      }
      // كل اختيار جديد بيقول هو بيتسأل في أنهي أوض.
      expect(sql2.contains("'rooms', jsonb_build_array('أوضة نوم')"), isTrue);
      expect(sql2.contains("'rooms', jsonb_build_array('دريسنج')"), isTrue);
    });

    test('تخزين تحت السرير بيتسأل في أوضة النوم كمان', () {
      expect(sql2.contains('under_bed_storage'), isTrue);
      expect(sql2.contains("'أوضة نوم'"), isTrue);
    });

    test('القيمة اللي مش في الكتالوج بتتحفظ نص مش بتترمي', () {
      expect(sql2.contains('array_to_string(v_left'), isTrue);
      expect(sql2.contains('value_text = excluded.value_text'), isTrue);
    });

    test('إعادة النقل ما بتلمسش إجابة جاية من الشاشة أو الورشة', () {
      expect(sql2.contains("where public.request_answers.source = 'legacy'"),
          isTrue);
    });

    test('الميجريشن التاني مسجل في السجل', () {
      expect(
        sql2.contains(
            "values ('20270102000002', '20270102000002_journey_needs_options'"),
        isTrue,
      );
    });
  });
}
