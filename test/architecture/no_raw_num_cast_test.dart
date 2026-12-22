// حراسة الأرقام: أي cast مباشر لرقم على قيمة جاية من السيرفر يفشل التست.
//
// السبب حقيقي: شاشة «التنفيذ والتسليم» وقعت على جهاز المالك بـ
// type 'String' is not a subtype of type 'num?' لأن عمود numeric رجع String.
// المسار الوحيد المسموح هو lib/core/json_num.dart (asNum/asInt/asDouble…).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الأنماط الممنوعة في lib خارج ملف المساعد نفسه.
final _forbidden = <String, RegExp>{
  'as num': RegExp(r'\bas num\b'),
  'as num?': RegExp(r'\bas num\?'),
  'as int?': RegExp(r'\bas int\?'),
  'as double?': RegExp(r'\bas double\?'),
};

void main() {
  test('مفيش cast مباشر لرقم على قيم السيرفر خارج json_num.dart', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('core/json_num.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        for (final entry in _forbidden.entries) {
          if (entry.value.hasMatch(line)) {
            offenders.add('${f.path}:${i + 1} → ${entry.key}');
          }
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'استخدم asNum/asInt/asDouble/asDoubleOrNull/asIntOrNull من '
          'lib/core/json_num.dart بدل الكاست المباشر:\n${offenders.join('\n')}',
    );
  });
}
