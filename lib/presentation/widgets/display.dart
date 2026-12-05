import 'package:flutter/material.dart';

import '../../core/enums.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'common.dart';
import 'feedback.dart';
import 'status_chips.dart';

/// Circular progress ring used on C3/C6/C14.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 48,
    this.label,
  });

  /// 0..1
  final double value;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: size * 0.09,
              backgroundColor: AppColors.oak200,
              valueColor: const AlwaysStoppedAnimation(AppColors.buttonBrown),
            ),
          ),
          if (label != null) Text(label!, style: AppText.tiny),
        ],
      ),
    );
  }
}

/// Version badge for quotes (v1, v2 ...).
class VersionBadge extends StatelessWidget {
  const VersionBadge({super.key, required this.version});

  final int version;

  @override
  Widget build(BuildContext context) {
    return AppChip(
      label: 'نسخة $version',
      backgroundColor: AppColors.oak200,
      textColor: AppColors.textBrown,
    );
  }
}

/// Lock badge shown on permission-locked fields.
class LockBadge extends StatelessWidget {
  const LockBadge({super.key, this.label = 'للمالك فقط'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppChip(
      label: label,
      backgroundColor: AppColors.oak100,
      textColor: AppColors.oak600,
      icon: Icons.lock_outline,
    );
  }
}

/// One row of a quote: title, spec summary, availability + feasibility chips.
class QuoteItemRow extends StatelessWidget {
  const QuoteItemRow({
    super.key,
    required this.title,
    this.subtitle,
    this.availability,
    this.feasibility,
    this.priceLabel,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final AvailabilityStatus? availability;
  final FeasibilityStatus? feasibility;
  final String? priceLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.bodyMedium)),
              if (priceLabel != null) Text(priceLabel!, style: AppText.section),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.x1),
            Text(subtitle!, style: AppText.caption),
          ],
          if (availability != null || feasibility != null) ...[
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x1,
              children: [
                if (availability != null)
                  AvailabilityChip(status: availability!),
                if (feasibility != null) FeasibilityChip(status: feasibility!),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Production stage timeline item (C14/C20).
class StageTimelineItem extends StatelessWidget {
  const StageTimelineItem({
    super.key,
    required this.title,
    required this.isDone,
    this.isCurrent = false,
    this.dateLabel,
    this.photoCount,
    this.delayReason,
  });

  final String title;
  final bool isDone;
  final bool isCurrent;
  final String? dateLabel;
  final int? photoCount;
  final String? delayReason;

  @override
  Widget build(BuildContext context) {
    final color = isDone
        ? AppColors.sage600
        : isCurrent
        ? AppColors.buttonBrown
        : AppColors.oak300;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: isDone || isCurrent ? color : AppColors.white,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
              child: isDone
                  ? const Icon(Icons.check, size: 12, color: AppColors.white)
                  : null,
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.x3),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.bodyMedium.copyWith(
                    color: isDone || isCurrent
                        ? AppColors.deepText
                        : AppColors.oak500,
                  ),
                ),
                if (dateLabel != null || photoCount != null)
                  Text(
                    [
                      if (dateLabel != null) dateLabel!,
                      if (photoCount != null) '$photoCount صور',
                    ].join(' · '),
                    style: AppText.caption,
                  ),
                if (delayReason != null)
                  Text(
                    delayReason!,
                    style: AppText.caption.copyWith(color: AppColors.clay700),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Customer reference sheet" reused in staff review and carpenter view.
/// Shows request photos with their notes; caller decides visibility
/// (only after contract freeze for carpenters - enforced by data layer).
class CustomerReferenceSheet extends StatelessWidget {
  const CustomerReferenceSheet({
    super.key,
    required this.items,
    this.onItemTap,
  });

  final List<ReferenceSheetItem> items;
  final ValueChanged<int>? onItemTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const AppEmptyState(
        title: 'مفيش صور مرجعية',
        icon: Icons.photo_library_outlined,
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppSpacing.x2,
        mainAxisSpacing: AppSpacing.x2,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        return InkWell(
          onTap: onItemTap == null ? null : () => onItemTap!(i),
          borderRadius: BorderRadius.circular(AppRadius.tile),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.tile),
            child: Container(
              color: AppColors.oak200,
              child: item.imageUrl == null
                  ? const Icon(Icons.image_outlined, color: AppColors.oak500)
                  : Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.oak500,
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class ReferenceSheetItem {
  const ReferenceSheetItem({this.imageUrl, this.note, this.pinCount = 0});

  final String? imageUrl;
  final String? note;
  final int pinCount;
}
