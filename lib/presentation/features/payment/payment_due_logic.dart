part of 'payment_due_screen.dart';

/// تقسيم الدفعات: المستحق دلوقتي، القادمة، والمسجّلة — منطق بس، من غير رسم.
class _PaymentSections {
  const _PaymentSections({
    required this.dueNow,
    required this.upcoming,
    required this.recorded,
  });

  factory _PaymentSections.from(List<OrderPaymentRow> rows) {
    final dueNow = rows.where((row) => row.dueNow).firstOrNull;
    return _PaymentSections(
      dueNow: dueNow,
      upcoming: [
        for (final row in rows)
          if (row.id != dueNow?.id && row.state != 'paid') row,
      ],
      // المدفوع بيتعرض مع إثباته ورقمه — مش بيختفي بعد ما الورشة تأكده.
      recorded: [
        for (final row in rows)
          if (row.state == 'paid') row,
      ],
    );
  }

  final OrderPaymentRow? dueNow;
  final List<OrderPaymentRow> upcoming;
  final List<OrderPaymentRow> recorded;
}

/// أرقام الكارت العلوي: الإجمالي، المدفوع، المتبقي، والنسبة.
class _CostBreakdown {
  const _CostBreakdown({
    required this.total,
    required this.paid,
    required this.remaining,
  });

  factory _CostBreakdown.from(Map<String, dynamic> cost) {
    num read(String key) => asNum(cost[key]) ?? 0;
    return _CostBreakdown(
      total: read('total_egp'),
      paid: read('paid_egp'),
      remaining: read('remaining_egp'),
    );
  }

  final num total;
  final num paid;
  final num remaining;

  bool get hasTotal => total > 0;
  double get paidRatio => hasTotal ? paid / total : 0;
  int get paidPercent =>
      hasTotal ? ((paid / total) * _kPercentScale).round() : 0;
}

