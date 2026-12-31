// اختبار قواعد الإلغاء: الزرار يظهر بس في الحالات اللي الخادم بيقبلها،
// ورسالة الرفض تبقى عربية مفهومة.
//
// شغّله بـ: flutter test test/requests/request_cancel_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/request_cancel.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';

void main() {
  group('cancelActionFor', () {
    test('المسودة تتشال من المسودات', () {
      expect(
        cancelActionFor(status: 'draft', draft: true),
        RequestCancelAction.discardDraft,
      );
      // مسودة اتحفظت بحالة تانية: برضه مسودة.
      expect(
        cancelActionFor(status: 'submitted', draft: true),
        RequestCancelAction.discardDraft,
      );
    });

    test('الطلب قبل التعاقد بيتلغي', () {
      for (final status in <String>[
        'submitted',
        'in_review',
        'awaiting_customer',
        'quoted',
        'negotiating',
        'verification_requested',
        'awaiting_contract',
      ]) {
        expect(
          cancelActionFor(status: status, draft: false),
          RequestCancelAction.cancelRequest,
          reason: status,
        );
      }
    });

    test('من التعاقد وطالع مفيش إلغاء', () {
      for (final status in blockedCancelStatuses) {
        expect(
          cancelActionFor(status: status, draft: false),
          RequestCancelAction.none,
          reason: status,
        );
      }
    });

    test('مسودة ملغية خلاص مالهاش زرار تاني', () {
      expect(
        cancelActionFor(status: 'cancelled', draft: true),
        RequestCancelAction.none,
      );
    });
  });

  group('cancelErrorMessage', () {
    test('رفض الخادم لمرحلة متقدمة', () {
      expect(
        cancelErrorMessage(Exception('cannot_cancel_at_this_stage')),
        contains('مينفعش تتلغي'),
      );
    });

    test('مش صاحب الطلب', () {
      expect(cancelErrorMessage(Exception('not_owner')), contains('مش مسموح'));
    });

    test('أي خطأ تاني', () {
      expect(
        cancelErrorMessage(Exception('timeout')),
        'مش قادرين نلغي، جرّب تاني.',
      );
    });
  });

  test('رسالة الإلغاء بالإنجليزي', () {
    final msg = cancelErrorMessage(
      Exception('cannot_cancel_at_this_stage'),
      isArabic: false,
    );
    expect(msg, contains('cannot be cancelled'));
    expect(RegExp(r'[\u0600-\u06FF]').hasMatch(msg), isFalse);
    expect(
      cancelErrorMessage(Exception('not_owner'), isArabic: false),
      'You are not allowed to cancel this request.',
    );
    expect(
      cancelErrorMessage(Exception('request_not_found'), isArabic: false),
      'The request does not exist.',
    );
    expect(
      cancelErrorMessage(Exception('timeout'), isArabic: false),
      'We cannot cancel right now. Try again.',
    );
  });

  group('تاب المسودات بعد الإلغاء', () {
    test('المسودة الحية في تاب المسودات', () {
      expect(inRequestsTab(RequestsTab.drafts, 'draft', true), isTrue);
      expect(inRequestsTab(RequestsTab.drafts, 'submitted', true), isTrue);
    });

    test('مسودة اتلغت خرجت من المسودات ونزلت المنتهية', () {
      // الخادم بيحط cancelled، والعميل مابيعملش أي خطوة تانية بعد كده،
      // فالـdraft بيفضل زي ما هو والصف لازم يختفي من المسودات بالحالة.
      expect(inRequestsTab(RequestsTab.drafts, 'cancelled', true), isFalse);
      expect(inRequestsTab(RequestsTab.completed, 'cancelled', true), isTrue);
    });

    test('الطلب الشغال مش في المسودات ولا في المنتهية', () {
      expect(inRequestsTab(RequestsTab.current, 'submitted', false), isTrue);
      expect(inRequestsTab(RequestsTab.drafts, 'submitted', false), isFalse);
      expect(inRequestsTab(RequestsTab.completed, 'submitted', false), isFalse);
    });
  });
}
