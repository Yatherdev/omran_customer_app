import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/enums.dart' show paintTierLabel;
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../widgets/common.dart';

/// Post-quote replacement for the photos card: request summary plus an
/// Amazon-style "what happens next" hint driven by the request status.
class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard({
    super.key,
    required this.request,
    required this.status,
  });

  final Map<String, dynamic> request;
  final String status;

  static String workTypeLabel(String? v) => switch (v) {
        'counter' => 'كونتر',
        'upholstery' => 'كبس',
        'painting' => 'دهانات',
        _ => '-',
      };

  /// One-line "what's next" hint per lifecycle stage.
  static String hintFor(String status) => switch (status) {
        'quoted' ||
        'negotiating' ||
        'verification_requested' =>
          'عرض السعر وصل — راجعه وأكّد طلبك عشان نبدأ التعاقد',
        'awaiting_contract' =>
          'طلبك مؤكد — اختار طريقة الدفع عشان نجهز العقد',
        'contracted' =>
          'العقد اتوقع — فريقنا هيبدأ التجهيز قريب',
        'in_production' =>
          'طلبك في مرحلة التنفيذ — هيوصلك تحديث مع كل مرحلة',
        'ready_for_delivery' =>
          'طلبك جاهز — حدد ميعاد الاستلام المناسب ليك',
        'delivered' || 'closed' =>
          'تم التسليم — استمتع بالنتيجة وضمانك شغال',
        _ => 'تابع حالة طلبك من هنا',
      };

  String? _sizeText() {
    final mode = request['size_mode'] as String?;
    final w = request['width_cm'] as num?;
    final d = request['depth_cm'] as num?;
    final h = request['height_cm'] as num?;
    final area = request['area_text'] as String?;
    if (mode == 'exact' && (w != null || d != null || h != null)) {
      final parts = <String>[
        if (w != null) '${w.toInt()}×',
        if (d != null) '${d.toInt()}×',
        if (h != null) '${h.toInt()}',
      ];
      if (parts.isNotEmpty) return '${parts.join(' ')} سم';
    }
    if (area?.isNotEmpty == true) return area;
    if (mode == 'approx') return 'مقاس تقريبي';
    return null;
  }

  String? _budgetText() {
    final min = request['budget_min'] as num?;
    final max = request['budget_max'] as num?;
    if (min == null && max == null) return null;
    String egp(num v) => NumberFormat('#,##0', 'en').format(v);
    if (min != null && max != null) return '${egp(min)} - ${egp(max)} ج.م';
    if (min != null) return 'من ${egp(min)} ج.م';
    return 'حتى ${egp(max!)} ج.م';
  }

  String? _placeText() {
    final parts = <String>[
      if ((request['floor'] as num?) != null) 'دور ${request['floor']}',
      if (request['has_elevator'] == true) 'فيه مصعد',
      if (request['has_elevator'] == false) 'مفيش مصعد',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلب';
    final workType = workTypeLabel(request['work_type'] as String?);
    final subtype = request['work_subtype'] as String?;
    final rows = <(String, String)>[
      ('القسم', category),
      (
        'نوع الشغل',
        subtype?.isNotEmpty == true
            ? '$workType · ${paintTierLabel(subtype)}'
            : workType,
      ),
      if (_sizeText() != null) ('المقاس', _sizeText()!),
      if (_budgetText() != null) ('الميزانية', _budgetText()!),
      if (_placeText() != null) ('المكان', _placeText()!),
      if ((request['notes'] as String?)?.isNotEmpty == true)
        ('ملاحظاتك', request['notes'] as String),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ملخص الطلب', style: AppText.section),
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 20, color: AppColors.hairline),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 76,
                  child: Text(rows[i].$1,
                      style: AppText.caption
                          .copyWith(color: AppColors.muted)),
                ),
                Expanded(
                  child: Text(rows[i].$2, style: AppText.bodyMedium),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.accentGold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline,
                    size: 18, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hintFor(status),
                    style: AppText.caption.copyWith(
                      color: AppColors.heading,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
