import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/enums.dart' show paintTierLabel;
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../widgets/common.dart';
import '../requests_screen.dart' show requestStatusLabel;
import 'journey_timeline.dart';

/// Top card of the detail screen: category + work type + status pill +
/// the tappable journey timeline.
class DetailHeaderCard extends StatelessWidget {
  const DetailHeaderCard({
    super.key,
    required this.request,
    required this.status,
    required this.onStageTap,
    required this.interactiveStages,
  });

  final Map<String, dynamic> request;
  final String status;
  final void Function(int stage) onStageTap;
  final Set<int> interactiveStages;

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلب';
    final createdAt = DateTime.tryParse(
      request['created_at'] as String? ?? '',
    );
    final subtype = request['work_subtype'] as String?;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category, style: AppText.section),
                    const SizedBox(height: 4),
                    Text(
                      'نوع الشغل: ${OrderSummaryWorkType.label(request['work_type'] as String?)}'
                      '${subtype?.isNotEmpty == true ? ' · ${paintTierLabel(subtype)}' : ''}'
                      '${createdAt != null ? ' · ${DateFormat('d MMM yyyy', 'ar').format(createdAt)}' : ''}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              _StatusPill(label: requestStatusLabel(status)),
            ],
          ),
          if (status != 'rejected' && status != 'cancelled') ...[
            const SizedBox(height: 18),
            JourneyTimeline(
              status: status,
              onStageTap: onStageTap,
              interactiveStages: interactiveStages,
            ),
          ],
        ],
      ),
    );
  }
}

/// Small helper so the header doesn't duplicate the work-type mapping.
abstract final class OrderSummaryWorkType {
  static String label(String? v) => switch (v) {
        'counter' => 'كونتر',
        'upholstery' => 'كبس',
        'painting' => 'دهانات',
        _ => '-',
      };
}

/// Gold status pill used in the detail header.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: AppColors.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
