import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/env.dart';

/// بوابة الحساب التجريبي: لازم تفضل مقفولة إلا في debug.
void main() {
  group('dev bypass gate', () {
    test('مقفول لما مفيش DEV_BYPASS_* في البناء', () {
      expect(Env.devBypassPhone, isEmpty);
      expect(Env.devBypassEmail, isEmpty);
      expect(Env.devBypassPassword, isEmpty);
      expect(Env.devBypassEnabled, isFalse);
    });

    test('حارس الإصدار مش بيفشّل بناء مش release', () {
      expect(kReleaseMode, isFalse);
      expect(Env.assertReleaseConfigured, returnsNormally);
    });
  });
}
