import '../../../core/formatters.dart';
import '../../../core/payment_names.dart';
import '../../../core/json_num.dart';
import '../../../widgets/omran_surfaces.dart';
import '../quote/quote_document.dart';
import 'contract_sign_view.dart';

/// دوال تحويل رد `get_order_contract` لعقد العرض (_ContractBody).
/// كل دالة بتشيل الصفوف/الخانات الفاضية — مفيش «٠» ولا شرطة.

/// اسم الدفعة — والشرط بيقعد سطر تحته، مش على نفس السطر.
String contractPaymentTitle(Map<String, dynamic> p) =>
    paymentKindTitle(p['kind'] as String? ?? '');

String contractPaymentState(Map<String, dynamic> p) {
  switch (p['state'] as String?) {
    case 'paid':
      return 'مدفوعة';
    case 'under_review':
      return 'بانتظار التأكيد';
    case 'rejected':
      return 'محتاج ترفع تاني';
    case 'unknown':
      return 'اتأكد من صفحة الدفعات';
    default:
      return p['due_now'] == true ? 'مستحقة' : 'مش مستحقة';
  }
}

/// اسم التوقيع اللي بيتسجل على العقد: المسافات الزايدة بتتشال، والفاضي
/// مش توقيع. العقد بيتبعت بالاسم ده — مش باسم العميل من البروفايل، اللي
/// ممكن يكون فاضي أصلاً.
String? validateSignatureName(String? raw) {
  final name = (raw ?? '').trim();
  return name.isEmpty ? null : name;
}

/// بنود الملخص من بنود العرض — اللي ملهوش مبلغ أو كمية بيتشال.
List<OmranContractLine> contractLines(Map<dynamic, dynamic> c) {
  final raw = (c['lines'] as List?) ?? const [];
  return <OmranContractLine>[
    for (final it in raw.whereType<Map<dynamic, dynamic>>())
      OmranContractLine(
        title: (it['title'] as String? ?? '').trim(),
        // الكمية الصحيحة تطلع «١» مش «١٫٠».
        qty: asNum(it['qty']) != null && asNum(it['qty'])! > 0
            ? (asNum(it['qty'])! == asNum(it['qty'])!.roundToDouble()
                ? formatNumberAr(asNum(it['qty'])!)
                : formatNumberAr(asNum(it['qty'])!, decimals: 1))
            : null,
        // الرقم لوحده — «ج.م» مكتوبة مرة واحدة في عنوان العمود.
        amount: asNum(it['amount']) != null && asNum(it['amount'])! > 0
            ? formatNumberAr(asNum(it['amount'])!)
            : null,
      ),
  ].where((l) => l.title.isNotEmpty).toList();
}

/// صفوف الدفعات: المبلغ والنسبة والحالة من الرد، واللي ملهوش مبلغ بيتشال.
List<OmranContractPayment> contractPayments(Map<dynamic, dynamic> c) {
  final raw = (c['payments'] as List?) ?? const [];
  return <OmranContractPayment>[
    for (final p in raw.whereType<Map<dynamic, dynamic>>())
      if (asNum(p['amount_egp']) != null && asNum(p['amount_egp'])! > 0)
        OmranContractPayment(
          title: contractPaymentTitle(Map<String, dynamic>.from(p)),
          note: paymentKindStage(p['kind'] as String? ?? '').isEmpty
              ? null
              : paymentKindStage(p['kind'] as String? ?? ''),
          amount: formatNumberAr(asNum(p['amount_egp'])!),
          percent: asNum(p['percent']) != null
              ? quotePercentAr(asNum(p['percent'])!)
              : null,
          state: p['state'] == null
              ? 'لسه'
              : contractPaymentState(Map<String, dynamic>.from(p)),
          tone: contractPaymentState(Map<String, dynamic>.from(p)) == 'مدفوعة'
              ? OmranPillTone.success
              : OmranPillTone.warm,
        ),
  ];
}

/// خانات الأرقام: مدة التنفيذ والضمان والاستبدال — اللي مش في البيانات بيتشال.
List<OmranContractStat> contractStats(Map<dynamic, dynamic> c) {
  final out = <OmranContractStat>[];
  final lead = asNum(c['lead_days']);
  if (lead != null && lead > 0) {
    out.add(OmranContractStat(value: formatCountAr(lead), label: 'يوم تنفيذ'));
  }
  final w = asNum(c['warranty_months']);
  final wt = (c['warranty_text'] as String? ?? '').trim();
  if (w != null && w > 0) {
    out.add(OmranContractStat(value: formatCountAr(w), label: 'شهر ضمان'));
  } else if (wt.isNotEmpty) {
    out.add(OmranContractStat(value: wt, label: 'ضمان'));
  }
  final r = asNum(c['replacement_days']);
  if (r != null && r > 0) {
    out.add(OmranContractStat(value: formatCountAr(r), label: 'يوم استبدال'));
  }
  return out;
}
