import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/env.dart';

/// بوابة الإعدادات: مفيش مشروع افتراضي في الكود، والبناء من غير إعدادات
/// بيقف برسالة بتقول الناقص بالاسم. وبوابة الحساب التجريبي مقفولة إلا في
/// debug.
void main() {
  group('settings gate', () {
    test('مفيش أي إعدادات افتراضية في الكود', () {
      expect(Env.supabaseUrl, isEmpty);
      expect(Env.supabaseAnonKey, isEmpty);
      expect(Env.isSupabaseConfigured, isFalse);
    });

    test('الناقص بيتسمى بالاسم', () {
      expect(
        Env.missingSupabaseDefines,
        <String>['SUPABASE_URL', 'SUPABASE_ANON_KEY'],
      );
    });

    test('البناء من غير إعدادات بيقف برسالة فيها الناقص والأمر', () {
      expect(
        Env.assertReleaseConfigured,
        throwsA(
          isA<StateError>().having(
            (StateError e) => e.message,
            'message',
            allOf(
              contains('SUPABASE_URL'),
              contains('SUPABASE_ANON_KEY'),
              contains('env/dev.json'),
              contains('env/prod.json'),
            ),
          ),
        ),
      );
    });
  });

  group('dev bypass gate', () {
    test('مقفول لما مفيش DEV_BYPASS_* في البناء', () {
      expect(Env.devBypassPhone, isEmpty);
      expect(Env.devBypassEmail, isEmpty);
      expect(Env.devBypassPassword, isEmpty);
      expect(Env.devBypassEnabled, isFalse);
    });

    test('الحساب التجريبي مقفول برضه لو الإعدادات اتبعتت في debug', () {
      expect(kReleaseMode, isFalse);
      expect(Env.devBypassEnabled, isFalse);
    });
  });
}
