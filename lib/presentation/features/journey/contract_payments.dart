/// صفوف دفعات العقد من `get_order_contract.payments` كما هي من الداتابيز.
///
/// العقود القديمة اللي اتوقّعت قبل تقسيم الدفعات التلاتة مالهاش `payments`،
/// فبنعرض المقدم والرصيد من أرقام العقد نفسه — الرصيد من `balance_egp`،
/// وحالة المقدم مجهولة (مش «مدفوعة» على العميان).
library;

/// The contract's payment rows, straight from `get_order_contract.payments`.
/// Amount, percent, state and due_now are the database's; nothing here is
/// calculated.
List<Map<String, dynamic>> contractPaymentRows(Map<dynamic, dynamic> c) {
  final raw = c['payments'];
  if (raw is List && raw.isNotEmpty) {
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
  // Contracts issued before the three-stage migration only froze a deposit and
  // a balance. Show those two rather than an empty sheet.
  final total = (c['total_egp'] as num?) ?? 0;
  final deposit = (c['deposit_egp'] as num?) ?? 0;
  // الرصيد اللي العقد وقّعه، مش طرح في Dart. العقد القديم اللي مالوش رصيد
  // محفوظ بيفضل على الفرق بين الإجمالي والمقدم.
  final balance = (c['balance_egp'] as num?) ?? (total - deposit);
  return [
    {
      'kind': 'deposit',
      // العقد القديم مش مسجّل فيه حالة الدفعة، فبنقولها صريح بدل ما ندّعي
      // إنها مدفوعة.
      'amount_egp': deposit,
      'state': 'unknown',
      'due_now': false,
    },
    {
      'kind': 'delivery',
      'amount_egp': balance,
      'state': 'due',
      'due_now': false,
    },
  ];
}

