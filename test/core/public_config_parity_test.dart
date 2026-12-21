// قايستا «إيه اللي العميل يقدر يقراه من app_config» لازم يفضلوا متطابقين.
//
// فيه مكانين منفصلين بيعرّفوا نفس الحاجة: allowlist جوه الدالة
// get_public_config، وallowlist في سياسة الـRLS app_config_select. أي مفتاح
// بيتضاف في واحدة بس = عطل صامت (قراءة بترجع فاضي من غير خطأ).
//
// التست بيقرا آخر تعريف للاتنين من ملفات supabase/migrations بالترتيب.
// لو مش قادر يقرا واحدة منهم، **بيفشل برسالة واضحة** — مش بيعدّي بصمت.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// فروق معروفة ومقصودة دلوقتي (توحيد القايستين مؤجل — مخاطرة في نص سباق
/// الإطلاق). أي فرق جديد برّه القايمة دي بيفشّل التست.
const _knownDiff = <String>{
  'maintenance_mode',
  'maintenance_message_ar',
  'min_customer_app_build',
  'quote_vat_note_ar',
  'quote_terms_six_ar',
};

/// آخر مكان ظهرت فيه أي علامة من [markers] (مش حساس لحالة الحروف، لأن بعض
/// الـmigrations بتكتب CREATE OR REPLACE بحروف كابيتال).
int _lastIndexAny(String all, List<String> markers) {
  var best = -1;
  for (final m in markers) {
    for (final match
        in RegExp(RegExp.escape(m), caseSensitive: false).allMatches(all)) {
      if (match.start > best) best = match.start;
    }
  }
  return best;
}

Set<String> _quotedKeys(String s) =>
    RegExp(r"'([a-z0-9_]+)'").allMatches(s).map((m) => m.group(1)!).toSet();

void main() {
  test('قايستا app_config متطابقتين (ما عدا الفروق المعروفة)', () {
    final dir = Directory('supabase/migrations');
    expect(dir.existsSync(), isTrue, reason: 'مفيش مجلد migrations');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.sql'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(files, isNotEmpty, reason: 'مفيش ملفات migrations');
    final all = files.map((f) => f.readAsStringSync()).join('\n');

    // ١) الدالة: آخر تعريف، وبعده «where key in ( … )».
    final fnAt = _lastIndexAny(
        all, ['create or replace function public.get_public_config']);
    expect(fnAt, greaterThanOrEqualTo(0),
        reason: 'مش لاقي تعريف get_public_config في الـmigrations');
    final whereAt = all.indexOf('where key in', fnAt);
    expect(whereAt, greaterThan(fnAt),
        reason: 'تعريف get_public_config مش فيه «where key in» — التست مش قادر '
            'يقرا الـallowlist، وده فشل مقصود مش نجاح');
    expect(whereAt - fnAt, lessThan(3000),
        reason: '«where key in» بعيد أوي عن بداية التعريف — يمكن اتقري من دالة '
            'تانية. التست مش قادر يحدد الـallowlist');
    final openAt = all.indexOf('(', whereAt);
    final closeAt = all.indexOf(')', openAt);
    expect(openAt, greaterThan(whereAt));
    expect(closeAt, greaterThan(openAt));
    final fnKeys = _quotedKeys(all.substring(openAt, closeAt));

    // ٢) السياسة: آخر تعريف (create أو alter) لحد نهاية الجملة.
    final polAt = _lastIndexAny(all, [
      'create policy app_config_select',
      'alter policy app_config_select',
    ]);
    expect(polAt, greaterThanOrEqualTo(0),
        reason: 'مش لاقي تعريف app_config_select في الـmigrations');
    final polEnd = all.indexOf(';', polAt);
    expect(polEnd, greaterThan(polAt));
    final polKeys = _quotedKeys(all.substring(polAt, polEnd));

    // ٣) لو الاستخراج طلع ناقص، نفشل بصوت عالي.
    expect(fnKeys.length, greaterThan(4),
        reason: 'استخراج مفاتيح الدالة طلع $fnKeys — التست مش قادر يقراها');
    expect(polKeys.length, greaterThan(4),
        reason: 'استخراج مفاتيح السياسة طلع $polKeys — التست مش قادر يقراها');

    final fnOnly = fnKeys.difference(polKeys);
    final polOnly = polKeys.difference(fnKeys);
    final unexpected = <String>{
      ...fnOnly
          .where((k) => !_knownDiff.contains(k))
          .map((k) => '$k (في الدالة بس)'),
      ...polOnly
          .where((k) => !_knownDiff.contains(k))
          .map((k) => '$k (في السياسة بس)'),
    };

    expect(unexpected, isEmpty,
        reason: 'قايستا app_config اختلفوا. أي مفتاح في واحدة بس مش هيوصل '
            'للعميل من المسار التاني:\n${unexpected.join('\n')}');
  });
}
