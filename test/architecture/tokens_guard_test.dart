// حراسة التوكنز: أي رقم أو لون خام جديد في lib يفشل التست.
//
// مفيش توكنز ١٠٠٪ لسه، فالحراسة «سقف»: كل نوع ليه عدد مسجّل في
// `token_baseline.json`، والعدد مسموح ينزل وممنوع يزيد. لما ننضّف ملف
// بننزّل السقف معاه، فمفيش رجوع.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _themeDir = 'lib/core/theme/';

/// الأنماط اللي بنعدّها. الملفات اللي جوه core/theme مستثناة لأنها هي
/// التعريفات نفسها، وكذلك أسطر PDF (`pw.`) لأنها عالم تاني.
final _patterns = <String, RegExp>{
  'fontSize': RegExp(r'fontSize:\s*\d'),
  'rawColor': RegExp(r'Color\(0x'),
  'materialColor': RegExp(r'(?<!App)Colors\.[a-zA-Z]+'),
  'sizesF': RegExp(r'sizes\.f\(\s*\d'),
  'sizedBoxNumber': RegExp(r'SizedBox\((height|width):\s*\d'),
  'edgeInsetsNumber': RegExp(r'EdgeInsets\.(all|only|symmetric|fromLTRB)\(\s*\d'),
  'radiusNumber': RegExp(r'BorderRadius\.circular\(\s*\d'),
};

Map<String, int> _count() {
  final counts = <String, int>{for (final k in _patterns.keys) k: 0};
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    if (f.path.startsWith(_themeDir)) continue;
    for (final line in f.readAsLinesSync()) {
      if (line.contains('pw.')) continue;
      // استثناءات مقصودة: شفافية مش لون تصميم.
      final text = line.replaceAll('Colors.transparent', '');
      for (final e in _patterns.entries) {
        if (e.value.hasMatch(text)) counts[e.key] = counts[e.key]! + 1;
      }
    }
  }
  return counts;
}

void main() {
  test('مفيش رقم أو لون خام جديد برّه التوكنز', () {
    final baselineFile = File('test/architecture/token_baseline.json');
    expect(baselineFile.existsSync(), isTrue,
        reason: 'ملف السقف مش موجود: ${baselineFile.path}');
    final baseline =
        (jsonDecode(baselineFile.readAsStringSync()) as Map).cast<String, int>();
    final now = _count();
    final grown = <String>[];
    for (final e in now.entries) {
      final allowed = baseline[e.key] ?? 0;
      if (e.value > allowed) grown.add('${e.key}: ${e.value} > $allowed');
    }
    expect(grown, isEmpty,
        reason: 'أرقام/ألوان خام زادت — استخدم توكن من AppSpace/AppFont/AppSize/'
            'AppRadius/AppColors بدلها:\n${grown.join('\n')}');
  });
}
