import 'package:flutter/material.dart';

import 'package:omran/core/enums.dart';
import 'package:omran/presentation/presentation.dart';

/// Hidden component gallery (debug only). Lets us eyeball every shared
/// component in one scroll. Not linked in release builds.
class ComponentGallery extends StatelessWidget {
  const ComponentGallery({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(title: 'مكونات'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.x4),
        children: [
          const Center(child: Wordmark()),
          const SizedBox(height: AppSpacing.x4),
          const Center(child: AppIcon(size: 72)),
          const SizedBox(height: AppSpacing.x6),
          const AppButton(label: 'زر رئيسي', onPressed: null),
          const SizedBox(height: AppSpacing.x2),
          const AppButton(
            label: 'زر فاتح',
            style: AppButtonStyle.bright,
            onPressed: null,
          ),
          const SizedBox(height: AppSpacing.x2),
          const AppButton(
            label: 'زر حدود',
            style: AppButtonStyle.outline,
            onPressed: null,
          ),
          const SizedBox(height: AppSpacing.x2),
          const AppButton(
            label: 'زر نصي',
            style: AppButtonStyle.text,
            onPressed: null,
          ),
          const SizedBox(height: AppSpacing.x6),
          const Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: [
              AvailabilityChip(status: AvailabilityStatus.availableInStock),
              AvailabilityChip(status: AvailabilityStatus.pendingVerification),
              AvailabilityChip(status: AvailabilityStatus.unavailable),
              AvailabilityChip(status: AvailabilityStatus.alternativeSuggested),
              FeasibilityChip(status: FeasibilityStatus.feasible),
              FeasibilityChip(
                status: FeasibilityStatus.requiresTechnicalReview,
              ),
              FeasibilityChip(
                status: FeasibilityStatus.notFeasibleCurrentCapabilities,
              ),
              VersionBadge(version: 2),
              LockBadge(),
            ],
          ),
          const SizedBox(height: AppSpacing.x6),
          const ProgressRing(value: 0.6, label: '60%'),
          const SizedBox(height: AppSpacing.x6),
          const QuoteItemRow(
            title: 'كونتر مطبخ 3 أمتار',
            subtitle: 'مينيت 38مم · تشطيب مطفي',
            availability: AvailabilityStatus.availableInStock,
            feasibility: FeasibilityStatus.feasible,
            priceLabel: '12,500 ج.م',
          ),
          const SizedBox(height: AppSpacing.x4),
          const StageTimelineItem(
            title: 'القص',
            isDone: true,
            dateLabel: '1 ديسمبر',
          ),
          const StageTimelineItem(
            title: 'التجميع',
            isDone: false,
            isCurrent: true,
          ),
          const StageTimelineItem(
            title: 'التشطيب',
            isDone: false,
            delayReason: 'تأخير يومين بسبب الخامة',
          ),
          const SizedBox(height: AppSpacing.x6),
          AppTextField(label: 'الاسم', hint: 'اكتب اسمك'),
          const SizedBox(height: AppSpacing.x4),
          const OtpInput(onCompleted: _noop),
          const SizedBox(height: AppSpacing.x6),
          const PhotoSlot(
            label: 'شكل المطبخ العام',
            isRequired: true,
            photos: [],
          ),
          const SizedBox(height: AppSpacing.x4),
          const AppOfflineBanner(),
          const SizedBox(height: AppSpacing.x8),
        ],
      ),
    );
  }
}

void _noop(String _) {}
