/// دفعات العرض.
library;

import '../../core/json_num.dart';

class Payment {
  const Payment({
    required this.id,
    required this.label,
    required this.amount,
    this.dueDate,
    required this.status,
    this.paidAt,
    this.receiptPath,
    required this.sort,
  });

  final String id;
  final String label;
  final double amount;
  final String? dueDate;
  final String status; // paid | due | upcoming | overdue
  final String? paidAt;
  final String? receiptPath;
  final int sort;

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'] as String,
        label: j['label'] as String? ?? '',
        amount: asDouble(j['amount'], 0),
        dueDate: j['due_date'] as String?,
        status: j['status'] as String? ?? 'upcoming',
        paidAt: j['paid_at'] as String?,
        receiptPath: j['receipt_path'] as String?,
        sort: asInt(j['sort'], 0),
      );
}
