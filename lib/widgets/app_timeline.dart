import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

enum TimelineState { done, current, upcoming }

/// One stop on a vertical timeline. Pass isLast=false to draw the connector.
class AppTimelineStop extends StatelessWidget {
  const AppTimelineStop({
    super.key,
    required this.title,
    this.subtitle,
    this.state = TimelineState.upcoming,
    this.isLast = false,
    this.highlight = false,
  });

  final String title;
  final String? subtitle;
  final TimelineState state;
  final bool isLast;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final dotColor = switch (state) {
      TimelineState.done => AppColors.accent,
      TimelineState.current => AppColors.accent,
      TimelineState.upcoming => AppColors.border2,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.divider),
                ),
            ],
          ),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpace.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppType.bodyStrong.copyWith(
                      color: highlight ? AppColors.warm : AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: AppType.tiny.copyWith(color: AppColors.ink2)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
