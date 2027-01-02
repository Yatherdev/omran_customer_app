// أسئلة الشاشة وكتالوج الداتابيز لازم يكونوا نفس الحاجة.
//
// الشاشة بتبعت مفتاح السؤال ومفاتيح الاختيارات، والسيرفر بيرفض أي مفتاح
// مش في الكتالوج. الاختبار ده بيقرا ملفات الميجريشن ويقارنها بملف
// `lib/data/journey_flow_questions.dart`، فأي اختيار بيتغير في ناحية ويفضل
// في التانية بيوقع هنا قبل ما يوصل للعميل.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/journey_flow_questions.dart';

/// (مفتاح السؤال → {مفتاح الاختيار: النص العربي}) من ملفات الميجريشن،
/// بترتيب التنفيذ: أي تحديث لاحق بيغلب اللي قبله.
Map<String, Map<String, String>> _catalogFromMigrations() {
  const files = <String>[
    'supabase/migrations/20270102000001_journey_answers.sql',
    'supabase/migrations/20270102000003_journey_flow_questions.sql',
    'supabase/migrations/20270102000004_journey_flow_answers.sql',
    'supabase/migrations/20270102000005_journey_storage_merge.sql',
  ];
  final optionLine = RegExp(
      r"jsonb_build_object\('key','([a-z_0-9]+)','label_ar','([^']*)'");
  final out = <String, Map<String, String>>{};

  for (final path in files) {
    final sql = File(path).readAsStringSync();
    final lines = sql.split('\n');
    String? current;

    // ١ · الإدخال: سطر بيبدأ بمفتاح السؤال، واختياراته على السطور اللي بعده.
    for (final line in lines) {
      final head = RegExp(r"^\s*\('((?:room|order)\.[a-z_]+)'").firstMatch(line);
      if (head != null) {
        current = head.group(1)!;
        out.putIfAbsent(current, () => <String, String>{});
      } else if (RegExp(r'^\s*(update|insert|create|alter|on conflict|--|do)')
          .hasMatch(line)) {
        current = null;
      }
      if (current == null) continue;
      for (final m in optionLine.allMatches(line)) {
        out[current]![m.group(1)!] = m.group(2)!;
      }
    }

    // ٢ · تحديث اختيارات سؤال موجود: البلوك بيقول هو بيخص مين في آخره.
    for (final block in RegExp(
      r'update public\.journey_question_defs[\s\S]*?where d\.key = '
      r"'((?:room|order)\.[a-z_]+)'",
    ).allMatches(sql)) {
      final key = block.group(1)!;
      final options = out.putIfAbsent(key, () => <String, String>{});
      for (final m in optionLine.allMatches(block.group(0)!)) {
        options[m.group(1)!] = m.group(2)!;
      }
      // أسماء اختيارات معدّلة في قائمة values: ('key', 'label_ar', 'label_en')
      for (final m in RegExp(
        r"\('([a-z_0-9]+)', '([^']*)', '[^']*'\)",
      ).allMatches(block.group(0)!)) {
        if (options.containsKey(m.group(1)!)) {
          options[m.group(1)!] = m.group(2)!;
        }
      }
    }

    // ٣ · تصحيح أسماء اختيارات بصيغة case (فئة الخامة).
    for (final m in RegExp(
      "when '([a-z_0-9]+)' then o",
    ).allMatches(sql)) {
      final rest = sql.substring(m.end);
      final label = RegExp('"label_ar":"([^"]*)"').firstMatch(rest);
      if (label == null) continue;
      for (final entry in out.entries) {
        if (entry.value.containsKey(m.group(1)!)) {
          entry.value[m.group(1)!] = label.group(1)!;
        }
      }
    }
  }
  return out;
}

void main() {
  final catalog = _catalogFromMigrations();

  final questions = <FlowQuestion>[
    kStyleQuestion,
    kLevelQuestion,
    kWorkTypeQuestion,
    kLookQuestion,
    kGlossQuestion,
    kTopCabinetsQuestion,
    kCountertopQuestion,
    kDoorsQuestion,
    kAppliancesExistQuestion,
    kAppliancesQuestion,
  ];

  test('كل سؤال في الشاشة موجود في الكتالوج', () {
    for (final q in questions) {
      expect(catalog.containsKey(q.key), isTrue,
          reason: 'السؤال ${q.key} مش في الكتالوج');
    }
  });

  test('كل اختيار في الشاشة موجود بنفس المفتاح ونفس النص', () {
    for (final q in questions) {
      final options = catalog[q.key] ?? const <String, String>{};
      for (final o in q.options) {
        expect(options.containsKey(o.key), isTrue,
            reason: '${q.key} · الاختيار ${o.key} مش في الكتالوج');
        expect(options[o.key], o.labelAr,
            reason: '${q.key} · ${o.key}: النص مختلف عن الكتالوج');
      }
    }
  });

  test('مفيش اختيار في الكتالوج الشاشة مش بتعرضه — إلا اللي بيتخفي بقرار', () {
    // «اقتصادي» في فئة الخامة موجود للإجابات القديمة، و«متوازي» في شكل
    // المطبخ مش في التصميم المعتمد.
    const hidden = <String>{
      'room.level:economy',
      'room.kitchen_shape:parallel',
    };
    for (final q in questions) {
      final shown = {for (final o in q.options) o.key};
      for (final key in (catalog[q.key] ?? const <String, String>{}).keys) {
        if (hidden.contains('${q.key}:$key')) continue;
        expect(shown.contains(key), isTrue,
            reason: '${q.key} · الاختيار $key في الكتالوج ومش في الشاشة');
      }
    }
  });

  test('ميعاد الشغل: أربع اختيارات، والكتالوج زي الشاشة', () {
    final options = catalog['order.finish_time'] ?? const <String, String>{};
    expect(options.keys.toSet(),
        <String>{'within_month', 'one_to_three', 'more_than_three', 'undecided'});
  });

  test('الأسئلة اللي الشاشة بتعرضها لكل أوضة', () {
    expect(finishQuestionsFor('المطبخ').map((q) => q.key), <String>[
      'room.style',
      'room.level',
      'room.work_type',
      'room.finish_look',
      'room.gloss',
      'room.top_cabinets',
      'room.countertop',
    ]);
    // «خامة الضلف» اتشالت، وفتح الأبواب للدريسنج بس.
    expect(finishQuestionsFor('المطبخ').map((q) => q.key),
        isNot(contains('room.panel_material')));
    expect(finishQuestionsFor('دريسنج').map((q) => q.key),
        contains('room.doors'));
    // «التخزين في المطبخ» اتدمج في الاحتياجات: أدراج وضلف بقوا اختيارين
    // جوه سؤال «إيه اللي محتاجه في المطبخ؟»، والسؤال لوحده اتشال.
    expect(usageQuestionsFor('المطبخ').map((q) => q.key), <String>[
      'room.appliances_exist',
      'room.appliances',
    ]);
    expect(usageQuestionsFor('المطبخ').map((q) => q.key),
        isNot(contains('room.storage')));
    expect(usageQuestionsFor('أوضة نوم'), isEmpty);
  });
}
