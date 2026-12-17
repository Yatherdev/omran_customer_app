import 'package:flutter/material.dart';
import '../core/theme/theme.dart';


/// The one entry into the full-furnishing journey.
///
/// Sits on the home page under the current-order card. It is a card, not a
/// section tile: the customer taps it and walks the room-by-room journey, so it
/// has to read as "open this flow", not "this is one more room type".
class AppFullFurnishingCard extends StatelessWidget {
  const AppFullFurnishingCard({
    super.key,
    required this.title,
    required this.caption,
    required this.onTap,
  });

  final String title;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentSoft,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.iconSquareBorder, width: 1.5),
          ),
          child: Row(
            children: [
              // Walnut square with the house glyph: the same shape as the icon
              // square on a section card, filled with the accent colour so the
              // card cannot be mistaken for a section tile.
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: const Center(
                  child: Icon(Icons.home_outlined, size: 20, color: AppColors.onAccent),
                ),
              ),
              const SizedBox(width: AppSpace.blockGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppType.of(context).bodyStrong.copyWith(
                        fontSize: context.sizes.f(13.5),
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      style: AppType.of(context).caption.copyWith(
                        fontSize: context.sizes.f(10.5),
                        color: AppColors.ink2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Container(
                width: AppSize.iconSquare,
                height: AppSize.iconSquare,
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: const Center(
                  child: Icon(Icons.chevron_left, size: 18, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
