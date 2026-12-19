// اختبار ترجمة الأخطاء: كل نوع خطأ لازم يطلع رسالة عربية مفهومة + كود مختصر،
// والأكواد اللي الخادم بيرفعها في المشروع (pay_split_* / slot_full /
// booking_exists ...) لازم تتغطى كلها.
//
// شغّله بـ: flutter test test/core/app_failure_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_failure.dart';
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
        PostgrestException(message: 'JSON object requested, 0 rows', code: 'PGRST116'),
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

  group('كل أكواد السيرفر متغطية', () {
    // القايمة دي متسحوبة من الدوال الحية في الداتابيز (raise exception '...').
    // الاختبار بيمسك اللحظة اللي حد فيها بيشيل كود من الخريطة؛ ولو السيرفر رفع
    // كود جديد لازم يتضاف هنا وفي kProjectCodes.
    const serverCodes = <String>[
      'already_decided',
      'already_rated',
      'already_recorded',
      'already_resolved',
      'authoriser_and_reason_required',
      'bad_action',
      'bad_date',
      'bad_decision',
      'bad_deposit_percent',
      'bad_kind',
      'bad_method',
      'bad_path',
      'bad_position',
      'bad_rating',
      'bad_stage',
      'bad_state',
      'bad_status',
      'bad_storage_path',
      'bad_topic',
      'body_required',
      'booking_exists',
      'cannot_cancel_at_this_stage',
      'cannot_reject_at_this_stage',
      'category_required',
      'category_required_for_room',
      'change_already_pending',
      'change_pending',
      'deposit_missing',
      'draft_exists',
      'empty_reply',
      'err_no_contract',
      'err_stage_limit',
      'forbidden',
      'forbidden_columns',
      'media_required',
      'no_manager_review',
      'no_offer',
      'no_outstanding',
      'not_allowed',
      'not_authenticated',
      'not_closed',
      'not_current_offer',
      'not_draft',
      'not_found',
      'not_owner',
      'not_pending_review',
      'not_request_owner',
      'not_signed_in',
      'not_staff',
      'not_under_review',
      'not_waiting_for_customer',
      'not_your_request',
      'note_required',
      'offer_expired',
      'offer_not_open',
      'open_orders',
      'password_too_short',
      'pay_split_missing',
      'pay_split_not_100',
      'pay_split_zero_stage',
      'payment_not_payable',
      'photo_not_found',
      'quote_already_sent',
      'quote_has_no_items',
      'quote_locked',
      'quote_not_cancellable',
      'quote_not_found',
      'quote_required',
      'quote_total_is_zero',
      'receipt_not_issued',
      'request_already_submitted',
      'request_locked',
      'request_not_found',
      'rooms_required',
      'slot_full',
      'slot_not_free',
      'terms_required',
      'verification_already_pending',
      'version_not_found',
      'version_not_open',
      'warranty_months_out_of_range',
    ];

    test('مفيش كود سيرفر بيرجع «حصلت مشكلة» بدل رسالة مفهومة', () {
      final missing = serverCodes.where((c) => !isKnownProjectCode(c)).toList();
      expect(missing, isEmpty, reason: 'أكواد مش في kProjectCodes: $missing');
    });
  });
}
