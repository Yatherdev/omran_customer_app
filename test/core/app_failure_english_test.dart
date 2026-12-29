// تغطية الترجمة الإنجليزية للأخطاء: كل كود مشروع وكل نوع فشل لازم يكون له نص
// إنجليزي، والنص الإنجليزي مفيهوش حروف عربية.
//
// شغّله بـ: flutter test test/core/app_failure_english_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:omran/core/app_failure.dart';

final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  tearDown(() => AppFailure.useLanguage('ar'));

  test('كل كود مشروع له رسالة إنجليزية', () {
    final missing = <String>[
      for (final code in kProjectCodes.keys)
        if ((kProjectCodeMessagesEn[code] ?? '').trim().isEmpty) code,
    ];
    expect(missing, isEmpty, reason: 'أكواد من غير ترجمة: $missing');
  });

  test('كل نوع فشل له رسالة إنجليزية', () {
    for (final kind in AppFailureKind.values) {
      expect(
        (kFailureKindMessagesEn[kind] ?? '').trim(),
        isNotEmpty,
        reason: 'نوع من غير ترجمة: ${kind.name}',
      );
    }
  });

  test('مفيش حروف عربية في النصوص الإنجليزية', () {
    for (final e in kProjectCodeMessagesEn.entries) {
      expect(_arabic.hasMatch(e.value), isFalse, reason: e.key);
    }
    for (final e in kFailureKindMessagesEn.entries) {
      expect(_arabic.hasMatch(e.value), isFalse, reason: e.key.name);
    }
  });

  test('الفشل بيطلع بالعربي افتراضيًا', () {
    final f = failureFrom(
      PostgrestException(message: 'slot_full', code: 'P0001'),
    );
    expect(_arabic.hasMatch(f.message), isTrue);
  });

  test('الفشل بيطلع بالإنجليزي لما التطبيق إنجليزي', () {
    AppFailure.useLanguage('en');
    final code = failureFrom(
      PostgrestException(message: 'slot_full', code: 'P0001'),
    );
    expect(code.message, 'That time is full. Pick another time.');
    expect(code.code, 'SLOT-FULL');

    final offline = failureFrom(const SocketException('no route'));
    expect(_arabic.hasMatch(offline.message), isFalse);
    expect(offline.message, contains('No internet connection'));

    final unknown = failureFrom(StateError('boom'));
    expect(_arabic.hasMatch(unknown.message), isFalse);
  });
}
