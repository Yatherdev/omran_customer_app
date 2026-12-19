// اختبارات الجزء اللي مش محتاج داتابيز: تقسيم الدفعات، صفوف الدفعات،
// وقاعدة «عرض واحد لكل عرض» في قايمة العروض.
//
// الجزء اللي محتاج داتابيز (submit_order، payment_stage_reached، الإثباتات)
// في supabase/tests/payments.sql.
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/data/payment_repository.dart';
import 'package:omran/presentation/features/quote_doc/quote_shared.dart';

Map<String, dynamic> _quoteJson({
  int? first,
  int? making,
  int? delivery,
  double total = 48200,
}) =>
    {
      'offer_id': 'v1',
      'request_id': 'r1',
      'total': total,
      'items': const <dynamic>[],
      'pay_first_percent': first,
      'pay_making_percent': making,
      'pay_delivery_percent': delivery,
      'pay_first_egp': first == null ? null : total * first / 100,
      'pay_making_egp': making == null ? null : total * making / 100,
      'pay_delivery_egp': delivery == null ? null : total * delivery / 100,
    };

QuoteHistoryRow _row({
  required String quoteId,
  required String versionId,
  required int versionNo,
  bool isCurrent = false,
  DateTime? issuedAt,
}) =>
    QuoteHistoryRow(
      quoteId: quoteId,
      versionId: versionId,
      offerNumber: 'OM-$versionId',
      roomName: 'أوضة نوم',
      versionNo: versionNo,
      status: isCurrent ? 'sent' : 'superseded',
      issuedAt: issuedAt,
      validUntil: null,
      total: 48200,
      isCurrent: isCurrent,
      cancelledReason: null,
    );

void main() {
  group('تقسيم الدفعات التلاتي', () {
    test('٤٠/٣٠/٣٠ بيعدي ومجموعه ١٠٠', () {
      final s = PaymentRepository.snapshotFromJson(
          _quoteJson(first: 40, making: 30, delivery: 30));
      expect(s.hasSplit, isTrue);
      expect(s.splitTotal, 100);
      expect(s.splitIsValid, isTrue);
      expect(s.payFirstEgp, 19280);
      expect(s.payMakingEgp, 14460);
      expect(s.payDeliveryEgp, 14460);
    });

    test('مجموع مش ١٠٠ بيترفض', () {
      final s = PaymentRepository.snapshotFromJson(
          _quoteJson(first: 40, making: 40, delivery: 10));
      expect(s.hasSplit, isTrue);
      expect(s.splitTotal, 90);
      expect(s.splitIsValid, isFalse);
    });

    test('التلاتة فاضيين = مفيش تقسيم (العروض القديمة)', () {
      final s = PaymentRepository.snapshotFromJson(_quoteJson());
      expect(s.hasSplit, isFalse);
      expect(s.splitIsValid, isFalse);
    });

    test('ناقص واحد = مفيش تقسيم', () {
      final s = PaymentRepository.snapshotFromJson(
          _quoteJson(first: 40, making: 30));
      expect(s.hasSplit, isFalse);
    });
  });

  group('صف الدفعة', () {
    OrderPaymentRow row(String kind, String state, {bool dueNow = false}) =>
        OrderPaymentRow.fromJson({
          'id': 'p-$kind',
          'kind': kind,
          'amount_egp': 19280,
          'percent': 40,
          'state': state,
          'reject_reason': state == 'rejected' ? 'الصورة مش واضحة' : null,
          'due_now': dueNow,
        });

    test('التلات أنواع بأسمائها ومراحلها', () {
      expect(row('deposit', 'due').titleAr, 'الدفعة الأولى');
      expect(row('deposit', 'due').subtitleAr, 'عند الاعتماد');
      expect(row('making', 'due').titleAr, 'دفعة التصنيع');
      expect(row('making', 'due').subtitleAr, 'وقت التصنيع');
      expect(row('delivery', 'due').titleAr, 'دفعة التسليم');
      expect(row('delivery', 'due').subtitleAr, 'عند التسليم');
    });

    test('الحالات الخمسة بنص العميل', () {
      expect(row('making', 'due').stateAr, 'مستحقة');
      expect(row('making', 'under_review').stateAr, 'بانتظار تأكيد الورشة');
      expect(row('making', 'paid').stateAr, 'مدفوعة');
      expect(row('making', 'rejected').stateAr, 'محتاج ترفع تاني');
      expect(row('making', 'cancelled').stateAr, 'ملغية');
    });

    test('due_now جاي من الداتابيز ومش محسوب هنا', () {
      expect(row('making', 'due', dueNow: true).dueNow, isTrue);
      expect(row('delivery', 'due').dueNow, isFalse);
    });

    test('سبب الرفض بيوصل للعميل', () {
      expect(row('making', 'rejected').rejectReason, 'الصورة مش واضحة');
      expect(row('making', 'paid').rejectReason, isNull);
    });
  });

  group('قايمة العروض: عرض واحد لكل عرض', () {
    test('نسختين لنفس العرض = صف واحد، والنسخة الحالية هي اللي بتظهر', () {
      final rows = offersOf([
        _row(quoteId: 'q1', versionId: 'v1', versionNo: 1),
        _row(quoteId: 'q1', versionId: 'v2', versionNo: 2, isCurrent: true),
      ]);
      expect(rows.length, 1);
      expect(rows.single.versionId, 'v2');
    });

    test('عرضين مختلفين = صفين، والترتيب ثابت', () {
      final input = [
        _row(quoteId: 'q1', versionId: 'v1', versionNo: 1, isCurrent: true),
        _row(quoteId: 'q2', versionId: 'v3', versionNo: 1, isCurrent: true),
      ];
      final first = offersOf(input).map((r) => r.quoteId).toList();
      final second = offersOf(input).map((r) => r.quoteId).toList();
      expect(first, ['q1', 'q2']);
      expect(second, first);
    });

    test('بدون نسخة حالية: الأحدث هو اللي بيظهر', () {
      final rows = offersOf([
        _row(
            quoteId: 'q1',
            versionId: 'v1',
            versionNo: 1,
            issuedAt: DateTime(2026, 12, 1)),
        _row(
            quoteId: 'q1',
            versionId: 'v2',
            versionNo: 2,
            issuedAt: DateTime(2026, 12, 10)),
      ]);
      expect(rows.length, 1);
      expect(rows.single.versionId, 'v2');
    });
  });
}
