// اختبار ترجمة الأخطاء: كل نوع خطأ لازم يطلع رسالة عربية مفهومة + كود مختصر،
// والأكواد اللي الخادم بيرفعها في المشروع (pay_split_* / slot_full /
// booking_exists ...) لازم تتغطى كلها.
//
// شغّله بـ: flutter test test/core/app_failure_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_failure.dart';

import 'server_codes.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('أكواد المشروع المعروفة', () {
    test('pay_split_missing', () {
      final f = failureFrom(
        PostgrestException(message: 'pay_split_missing', code: 'P0001'),
      );
      expect(f.code, 'PAY-SPLIT');
      expect(f.projectCode, 'pay_split_missing');
      expect(f.message, contains('نسب الدفعات'));
      expect(f.retryable, isFalse);
    });

    test('pay_split_not_100', () {
      final f = failureFrom(
        PostgrestException(message: 'pay_split_not_100', code: 'P0001'),
      );
      expect(f.code, 'PAY-SPLIT-100');
      expect(f.message, contains('نسب الدفعات'));
    });

    test('pay_split_zero_stage', () {
      final f = failureFrom(
        PostgrestException(message: 'pay_split_zero_stage', code: 'P0001'),
      );
      expect(f.code, 'PAY-SPLIT-0');
      expect(f.message, isNotEmpty);
    });

    test('slot_full بيقبل «جرّب تاني»', () {
      final f = failureFrom(
        PostgrestException(message: 'slot_full', code: 'P0001'),
      );
      expect(f.code, 'SLOT-FULL');
      expect(f.kind, AppFailureKind.conflict);
      expect(f.retryable, isTrue);
      expect(f.message, contains('ميعاد'));
    });

    test('booking_exists', () {
      final f = failureFrom(
        PostgrestException(message: 'booking_exists', code: 'P0001'),
      );
      expect(f.code, 'BOOKING');
      expect(f.retryable, isFalse);
    });

    test('الكود بيتلقط حتى لو الرسالة فيها كلام قبله', () {
      final f = failureFrom(
        PostgrestException(
          message: 'new row violates: offer_expired (الطلب قديم)',
          code: 'P0001',
        ),
      );
      expect(f.projectCode, 'offer_expired');
      expect(f.code, 'OFFER-EXPIRED');
    });

    test('كل كود معروف بيرجّع رسالة عربية من غير حروف إنجليزي', () {
      for (final entry in kProjectCodes.entries) {
        final f = failureFrom(
          PostgrestException(message: entry.key, code: 'P0001'),
        );
        expect(f.code, isNotEmpty, reason: entry.key);
        expect(f.projectCode, entry.key, reason: entry.key);
        expect(f.message, isNotEmpty, reason: entry.key);
        expect(
          RegExp(r'[A-Za-z]').hasMatch(f.message),
          isFalse,
          reason: '${entry.key} بيرجّع نص إنجليزي: ${f.message}',
        );
      }
    });
  });

  group('مطابقة الأكواد على حدود الكلمة', () {
    test('forbidden_columns مش بتتحسب forbidden', () {
      final f = failureFrom(
        PostgrestException(message: 'forbidden_columns', code: 'P0001'),
      );
      expect(f.projectCode, 'forbidden_columns');
      expect(f.code, 'PERM');
    });

    test('الرسالة الإنجليزي الطويلة بتاخد الأولوية على الجزء اللي جواها', () {
      final f = failureFrom(
        PostgrestException(message: 'forbidden: owner only', code: 'P0001'),
      );
      expect(f.projectCode, 'forbidden: owner only');
      expect(f.message, contains('صاحب الطلب'));
    });

    test('contract is frozen', () {
      final f = failureFrom(
        PostgrestException(message: 'contract is frozen', code: 'P0001'),
      );
      expect(f.code, 'CONTRACT-FROZEN');
      expect(f.projectCode, 'contract is frozen');
    });

    test('payment not found or already paid', () {
      final f = failureFrom(
        PostgrestException(
          message: 'payment not found or already paid',
          code: 'P0001',
        ),
      );
      expect(f.code, 'PAY-404');
      expect(f.kind, AppFailureKind.notFound);
    });

    test('رسالة الباسورد', () {
      final f = failureFrom(
        PostgrestException(
          message: 'password must be at least 8 characters',
          code: 'P0001',
        ),
      );
      expect(f.code, 'PASS-SHORT');
      expect(f.retryable, isTrue);
    });
  });

  group('الشبكة والوقت', () {
    test('SocketException معناها مفيش نت', () {
      final f = failureFrom(const SocketException('failed host lookup'));
      expect(f.kind, AppFailureKind.offline);
      expect(f.code, 'NET');
      expect(f.message, contains('اتصال'));
    });

    test('TimeoutException معناها وقت', () {
      final f = failureFrom(TimeoutException('timed out'));
      expect(f.kind, AppFailureKind.timeout);
      expect(f.code, 'TIME');
    });

    test('نص فيه failed host lookup بيتعامل كـ مفيش نت', () {
      final f = failureFrom(Exception('ClientException: Failed host lookup'));
      expect(f.kind, AppFailureKind.offline);
    });
  });

  group('المصادقة والصلاحيات', () {
    test('invalid_credentials', () {
      final f = failureFrom(AuthException('invalid_credentials'));
      expect(f.kind, AppFailureKind.auth);
      expect(f.code, 'AUTH');
      expect(f.message, isNotEmpty);
    });

    test('session منتهية', () {
      final f = failureFrom(AuthException('JWT expired'));
      expect(f.kind, AppFailureKind.auth);
    });

    test('row level security معناها صلاحيات', () {
      final f = failureFrom(
        PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        ),
      );
      expect(f.kind, AppFailureKind.permission);
      expect(f.code, 'PERM');
    });
  });

  group('مش موجود وأخطاء الكود', () {
    test('PGRST116 معناها مش موجود', () {
      final f = failureFrom(
        PostgrestException(
          message: 'JSON object requested, 0 rows',
          code: 'PGRST116',
        ),
      );
      expect(f.kind, AppFailureKind.notFound);
      expect(f.code, '404');
    });

    test('خطأ في الكود نفسه بيتسجل UNK', () {
      final f = failureFrom(TypeError());
      expect(f.kind, AppFailureKind.unknown);
      expect(f.code, 'UNK');
      expect(f.retryable, isTrue);
    });

    test('أي حاجة تانية مش بتطلع نص إنجليزي للعميل', () {
      final f = failureFrom(Exception('Weird backend explosion'));
      expect(f.message, isNot(contains('Weird')));
      expect(f.code, isNotEmpty);
    });
  });

  group('العملية بتتسجل مع الفشل', () {
    test('operation بتتحفظ في الفشل', () {
      final f = failureFrom(Exception('x'), operation: 'fetch_my_requests');
      expect(f.operation, 'fetch_my_requests');
    });
  });

  group('كل رسايل السيرفر متغطية', () {
    // القايمة دي متولّدة من الدوال الحية في الداتابيز (tools/server_codes.py)،
    // مش مكتوبة بالإيد. الاختبار بيفشل لو السيرفر رفع رسالة جديدة من غير
    // ترجمة عربية في kProjectCodes.
    test('مفيش رسالة سيرفر بتوصل للعميل خام', () {
      final missing = <String>[];
      for (final message in kServerMessages) {
        final hit = projectCodeOf(message);
        if (hit.isEmpty) {
          missing.add(message);
          continue;
        }
        // الرسالة اللي هي نفسها مفتاح لازم تتطابق بنفسها، مش بكود جواها.
        if (kProjectCodes.containsKey(message) && hit != message) {
          missing.add('$message -> $hit');
        }
      }
      expect(missing, isEmpty, reason: 'رسايل من غير ترجمة: $missing');
    });

    test('مفيش رسالة عربية فاضية', () {
      for (final entry in kProjectCodes.entries) {
        expect(
          entry.value.message.trim(),
          isNotEmpty,
          reason: 'الكود ${entry.key} من غير رسالة',
        );
      }
    });
  });
}
