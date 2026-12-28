// قايمة العروض بتظهر امتى: عرض تقديري + عرض مؤكد = عرضين، والنسخ بتتلخّص.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/quote/quote_history.dart';

QuoteHistoryRow _row({
  required String quoteId,
  String? versionId,
  int versionNo = 1,
  String? confidence,
  bool current = false,
  String? issuedAt,
}) =>
    QuoteHistoryRow(
      quoteId: quoteId,
      versionId: versionId ?? '$quoteId-v$versionNo',
      offerNumber: 'OM-001175',
      roomName: 'مطبخ',
      versionNo: versionNo,
      status: 'sent',
      issuedAt: issuedAt == null ? null : DateTime.parse(issuedAt),
      validUntil: null,
      total: 100000,
      isCurrent: current,
      cancelledReason: null,
      pricingConfidence: confidence,
    );

void main() {
  test('أوضة واحدة: عرض تقديري + عرض مؤكد = صفين، فالقايمة بتظهر', () {
    final rows = [
      _row(quoteId: 'q1', versionNo: 1, confidence: 'estimate'),
      _row(quoteId: 'q1', versionNo: 2, confidence: 'confirmed'),
    ];
    expect(offersOf(rows).length, 2);
  });

  test('أوضة واحدة ونسختين من نفس النوع: صف واحد، فبتروح على الورقة', () {
    final rows = [
      _row(quoteId: 'q1', versionNo: 1, confidence: 'confirmed'),
      _row(
        quoteId: 'q1',
        versionNo: 2,
        confidence: 'confirmed',
        current: true,
        issuedAt: '2026-12-20T10:00:00Z',
      ),
    ];
    final offers = offersOf(rows);
    expect(offers.length, 1);
    // النسخة الحالية هي اللي بتفضل.
    expect(offers.single.versionNo, 2);
  });

  test('أوضتين: صفين، فالقايمة بتظهر', () {
    final rows = [
      _row(quoteId: 'q1', confidence: 'confirmed'),
      _row(quoteId: 'q2', confidence: 'confirmed'),
    ];
    expect(offersOf(rows).length, 2);
  });
}
