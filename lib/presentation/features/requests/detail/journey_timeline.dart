import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';


/// 5-stage request journey shown inside the detail header card.
/// Completed stages are tappable — the parent resolves the destination.
class JourneyTimeline extends StatelessWidget {
  const JourneyTimeline({
    super.key,
    required this.status,
    this.onStageTap,
    this.interactiveStages = const {},
  });

  final String status;

  /// Called with the stage index when the user taps a reached stage.
  final void Function(int stage)? onStageTap;

  /// Stages that show a chevron and respond to taps.
  final Set<int> interactiveStages;

  static const stages = [
    'استلام الطلب',
    'مراجعة الفريق',
    'عرض السعر',
    'توقيع العقد',
    'الإنتاج والتسليم',
  ];

  /// Index of the stage currently in progress; earlier stages are done.
  static int currentIndex(String status) => switch (status) {
        'draft' => 0,
        'submitted' || 'in_review' || 'awaiting_customer' => 1,
        'quoted' ||
        'negotiating' ||
        'verification_requested' =>
          2,
        'awaiting_contract' => 3,
        'contracted' ||
        'in_production' ||
        'ready_for_delivery' =>
          4,
        'delivered' || 'closed' => 5,
        _ => 0,
      };

  /// Whether the stage has been reached (done or current).
  static bool reached(int stage, String status) =>
      stage <= currentIndex(status);

  @override
  Widget build(BuildContext context) {
    final current = currentIndex(status);
    return Column(
      children: [
        for (var i = 0; i < stages.length; i++)
          _TimelineRow(
            title: stages[i],
            index: i,
            done: i < current,
            current: i == current && current < stages.length,
            upcoming: i > current,
            last: i == stages.length - 1,
            tappable: reached(i, status) &&
                interactiveStages.contains(i),
            onTap: () => onStageTap?.call(i),
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.title,
    required this.index,
    required this.done,
    required this.current,
    required this.last,
    required this.tappable,
    required this.upcoming,
    required this.onTap,
  });

  final String title;
  final int index;
  final bool done;
  final bool current;
  final bool last;
  final bool tappable;

  /// Stage not reached yet — shown muted with a "not yet" hint.
  final bool upcoming;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nodeColor = done || current ? AppColors.primary : AppColors.hairline;
    final content = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeColor,
                    border: current
                        ? Border.all(color: AppColors.accentGold, width: 3)
                        : null,
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 9, color: Colors.white)
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: done ? AppColors.primary : AppColors.hairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppText.of(context).bodyMedium.copyWith(
                            color: done || current
                                ? AppColors.heading
                                : AppColors.muted,
                            fontWeight: current
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                        if (upcoming)
                          Text(
                            'لسه ماوصلتش',
                            style: AppText.of(context).caption.copyWith(
                              color: AppColors.muted,
                              fontSize: context.sizes.f(10),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (tappable)
                    const Icon(Icons.chevron_left,
                        size: 18, color: AppColors.muted),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (!tappable) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: content,
    );
  }
}
