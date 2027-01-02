import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_skeleton.dart';
import '../requests/requests_screen.dart' show requestStatusLabelL10n;
import '../../../core/ui_copy.dart';

/// Live request summary on home: category, status chip, and a 3-step
/// progress line (الطلب / العرض والتعاقد / التنفيذ والتسليم).
class HomeCurrentRequestCard extends StatelessWidget {
  const HomeCurrentRequestCard({super.key, required this.request});

  final Map<String, dynamic> request;

  /// Milestone index reached for [status]:
  /// 0 = request received, 1 = quote/contract stage, 2 = production+delivery.
  static int _stageOf(String status) {
    if (const {
      'in_production',
      'ready_for_delivery',
      'delivered',
      'closed',
    }.contains(status)) {
      return 2;
    }
    if (const {
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'contracted',
    }.contains(status)) {
      return 1;
    }
    return 0;
  }

  static List<String> _steps(AppLocalizations l10n) => <String>[
    uiCopy(l10n, ar: 'طلبك', en: 'Your request'),
    uiCopy(l10n, ar: 'العرض والتعاقد', en: 'Offer and contract'),
    uiCopy(l10n, ar: 'التنفيذ والتسليم', en: 'Production and delivery'),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ??
        uiCopy(l10n, ar: 'طلبك', en: 'Your request');
    final status = request['status'] as String? ?? '';
    final stage = _stageOf(status);

    return AppCard(
      onTap: () => context.push('/request/${request['id']}'),
      padding: const EdgeInsets.all(AppSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.oak100,
                  borderRadius: BorderRadius.circular(AppRadius.banner),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: AppColors.textBrown,
                ),
              ),
              const SizedBox(width: AppSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).currentOrder,
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.muted),
                    ),
                    Text(
                      category,
                      style: AppText.of(
                        context,
                      ).sectionTitle.copyWith(color: AppColors.heading),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.x2,
                  vertical: AppSpace.s4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  requestStatusLabelL10n(AppLocalizations.of(context), status),
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.sage700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          _StepProgress(steps: _steps(l10n), currentStage: stage),
        ],
      ),
    );
  }
}

/// شكل كارت الطلب وهو بيتحمّل: نفس الكارت بمساحة فاضية بنفس المقاسات،
/// عشان الصفحة ما تنطش لما البيانات توصل.
class HomeRequestSkeleton extends StatelessWidget {
  const HomeRequestSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          AppSkeleton(height: 34, width: 210, radius: 12),
          SizedBox(height: AppSpace.x3),
          AppSkeleton(height: 26, radius: 12),
        ],
      ),
    );
  }
}

/// Horizontal 3-step progress line: filled line up to [currentStage],
/// nodes for each step, labels underneath.
class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.steps, required this.currentStage});

  final List<String> steps;
  final int currentStage;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: AppSpace.s18),
                decoration: BoxDecoration(
                  color: i <= currentStage
                      ? AppColors.sage600
                      : AppColors.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < currentStage
                      ? AppColors.sage600
                      : i == currentStage
                      ? AppColors.accentGold
                      : AppColors.oak100,
                  border: Border.all(
                    color: i <= currentStage
                        ? AppColors.sage600
                        : AppColors.hairline,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: i < currentStage
                      ? const Icon(
                          Icons.check,
                          size: 15,
                          color: AppColors.white,
                        )
                      : Text(
                          AppFormats.of(
                            AppLocalizations.of(context).localeName,
                          ).digits(i + 1),
                          style: AppText.of(context).caption
                              .copyWith(color: AppColors.muted)
                              .copyWith(
                                color: i == currentStage
                                    ? AppColors.onPrimary
                                    : AppColors.muted,
                              ),
                        ),
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                width: 74,
                child: Text(
                  steps[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(
                        color: i <= currentStage
                            ? AppColors.textBrown
                            : AppColors.oak500,
                      ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
