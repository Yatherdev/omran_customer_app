import 'package:flutter/material.dart';

import '../core/enums.dart';
import '../widgets/common.dart';
import '../core/theme/theme.dart';

/// Availability chip (green = available family, orange = pending,
/// red = problem, blue = alternative/info). Separate from feasibility.
class AvailabilityChip extends StatelessWidget {
  const AvailabilityChip({super.key, required this.status});

  final AvailabilityStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      AvailabilityStatus.availableInCatalog => (
        'في الكتالوج',
        AppColors.sage100,
        AppColors.sage800,
      ),
      AvailabilityStatus.availableInStock => (
        'في المخزن',
        AppColors.sage100,
        AppColors.sage800,
      ),
      AvailabilityStatus.availableFromSupplier => (
        'متاح من المورد',
        AppColors.sage100,
        AppColors.sage800,
      ),
      AvailabilityStatus.pendingVerification => (
        'قيد التحقق',
        AppColors.orangeChipBg,
        AppColors.orangeChipText,
      ),
      AvailabilityStatus.unavailable => (
        'غير متاح',
        AppColors.clay100,
        AppColors.clay800,
      ),
      AvailabilityStatus.discontinued => (
        'متوقف',
        AppColors.clay100,
        AppColors.clay800,
      ),
      AvailabilityStatus.alternativeSuggested => (
        'بديل مقترح',
        AppColors.infoChipBg,
        AppColors.infoChipText,
      ),
    };
    return AppChip(label: label, backgroundColor: bg, textColor: fg);
  }
}

/// Feasibility chip (green = feasible family, orange = review,
/// red = not feasible, blue = pending approval).
class FeasibilityChip extends StatelessWidget {
  const FeasibilityChip({super.key, required this.status});

  final FeasibilityStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      FeasibilityStatus.feasible => (
        'ممكن تنفيذه',
        AppColors.sage100,
        AppColors.sage800,
      ),
      FeasibilityStatus.feasibleWithConditions => (
        'ممكن بشروط',
        AppColors.sage100,
        AppColors.sage800,
      ),
      FeasibilityStatus.requiresTechnicalReview => (
        'مراجعة فنية',
        AppColors.orangeChipBg,
        AppColors.orangeChipText,
      ),
      FeasibilityStatus.requiresDesignModification => (
        'يحتاج تعديل تصميم',
        AppColors.orangeChipBg,
        AppColors.orangeChipText,
      ),
      FeasibilityStatus.notFeasibleCurrentCapabilities => (
        'مش ممكن حاليًا',
        AppColors.clay100,
        AppColors.clay800,
      ),
      FeasibilityStatus.pendingApproval => (
        'بانتظار الاعتماد',
        AppColors.infoChipBg,
        AppColors.infoChipText,
      ),
    };
    return AppChip(label: label, backgroundColor: bg, textColor: fg);
  }
}
