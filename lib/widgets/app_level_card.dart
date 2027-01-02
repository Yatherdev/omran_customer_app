import 'package:flutter/material.dart';
import 'app_chip.dart';
import '../core/theme/theme.dart';
import 'selectable_card.dart';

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
    return SelectableCard(
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s2),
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
          const SizedBox(width: AppSpace.s9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: AppText.of(context).cardTitle),
                    ),
                    if (badge != null) AppPill(label: badge!),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  caption,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.ink2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
