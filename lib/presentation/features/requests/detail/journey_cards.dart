import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatters.dart';
import '../../../../data/journey_repository.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../widgets/common.dart';
import '../../../../data/realtime_db_tick.dart';

/// get_order_journey snapshot for the tracking screen (one call).
final orderJourneyProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
  (ref, id) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(journeyRepositoryProvider).journey(id);
  },
);

/// «القطع في الطلب» — wrapped chips, one per offer item.
class PiecesChips extends StatelessWidget {
  const PiecesChips({super.key, required this.items});
  final List items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: Text('القطع في الطلب', style: AppText.section)),
            Text('${formatCountAr(items.length)} قطع',
                style: AppText.tiny
                    .copyWith(color: AppColors.disabledText)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final it in items)
            if ((it['title'] as String? ?? '').isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.cardTop,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Text(it['title'] as String,
                    style: AppText.tiny.copyWith(color: AppColors.body)),
              ),
        ]),
      ],
    );
  }
}

/// Cost card: total + paid/balance + server paid-percent track.
class CostCard extends StatelessWidget {
  const CostCard({super.key, required this.cost});
  final Map cost;

  @override
  Widget build(BuildContext context) {
    final pct = (cost['paid_percent'] as num?)?.toInt() ?? 0;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('التكلفة', style: AppText.section),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('الإجمالي',
                  style: AppText.caption
                      .copyWith(color: AppColors.muted)),
              const Spacer(),
              Text(formatEgp(cost['total_egp'] as num?),
                  style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 4,
              backgroundColor: const Color(0xFFEFE9E0),
              valueColor:
                  const AlwaysStoppedAnimation(AppColors.accent),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                    'اتدفع ${formatEgp(cost['paid_egp'] as num?)} (${formatCountAr(pct)}٪)',
                    style: AppText.tiny
                        .copyWith(color: AppColors.body)),
              ),
              Text('الباقي ${formatEgp(cost['remaining_egp'] as num?)}',
                  style: AppText.tiny
                      .copyWith(color: AppColors.body)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Delivery strip: expected date / lead time / warranty — hides unknowns.
class DeliveryStrip extends StatelessWidget {
  const DeliveryStrip({super.key, required this.delivery});
  final Map delivery;

  @override
  Widget build(BuildContext context) {
    final cells = <(String, String)>[
      ('التسليم المتوقع', formatDateAr(delivery['expected_date'] as String?)),
      ('مدة التنفيذ',
          delivery['lead_days'] == null
              ? ''
              : '${formatCountAr(delivery['lead_days'] as num?)} يوم'),
      ('الضمان', delivery['warranty'] as String? ?? ''),
    ].where((c) => c.$2.isNotEmpty).toList();
    if (cells.isEmpty) return const SizedBox.shrink();

    return AppCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0)
                const VerticalDivider(
                    width: 1, color: Color(0xFFEFE9E0), thickness: 1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 10),
                  child: Column(
                    children: [
                      Text(cells[i].$1,
                          style: AppText.tiny.copyWith(
                              letterSpacing: 0.9,
                              color: AppColors.labelSection)),
                      const SizedBox(height: 4),
                      Text(cells[i].$2,
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
