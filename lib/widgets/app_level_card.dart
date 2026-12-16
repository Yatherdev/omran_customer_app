import 'package:flutter/material.dart';
import 'app_chip.dart';
import '../core/theme/theme.dart';

/// One row of the materials level list: 18px radio at the start, name 13/700,
/// explanation 10.5/#7A6B5E. Chosen: walnut border, #F7F2EB fill, filled radio.
class AppLevelCard extends StatelessWidget {
  const AppLevelCard({
    super.key,
    required this.title,
    required this.caption,
    this.selected = false,
    this.onTap,
    this.badge,
  });

  final String title;
  final String caption;
  final bool selected;
  final VoidCallback? onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accentSoft : AppColors.paper,
      borderRadius: BorderRadius.circular(AppRadius.noteCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.noteCard),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.noteCard),
            border: Border.all(color: selected ? AppColors.primary : AppColors.inputBorder, width: 1.5),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.inputBorder,
                      width: 1.8,
                    ),
                  ),
                  child: selected
                      ? const Center(
                          child: SizedBox(
                            width: 8,
                            height: 8,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title, style: AppType.of(context).title)),
                        if (badge != null) AppPill(label: badge!),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(caption, style: AppType.of(context).caption.copyWith(color: AppColors.ink2)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
