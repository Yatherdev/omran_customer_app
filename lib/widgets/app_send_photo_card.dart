import 'package:flutter/material.dart';
import '../core/theme/theme.dart';


/// The home status card when the customer has no order yet.
///
/// The spot is never empty: with an order it shows the order journey, without one
/// it shows this invitation. Tapping it starts a request, the same place the hero
/// card's «ابدأ طلب جديد» button goes.
class AppSendPhotoCard extends StatelessWidget {
  const AppSendPhotoCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.inputBorder, width: 1.5),
          ),
          child: Row(
            children: [
              // A photo placeholder, not an icon: the card is asking for a photo.
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.thumbFill1,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                  border: Border.all(color: AppColors.dashed),
                ),
                child: const Center(
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 20,
                    color: AppColors.ink2,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.blockGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'اختار أوضتك',
                      style: AppType.of(context).bodyStrong.copyWith(
                        fontSize: context.sizes.f(13),
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'وتابع طلبك مع الفريق',
                      style: AppType.of(context).caption.copyWith(
                        fontSize: context.sizes.f(10.5),
                        color: AppColors.ink2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Container(
                width: AppSize.iconSquare,
                height: AppSize.iconSquare,
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: const Center(
                  child: Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
