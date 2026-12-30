import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/hero_carousel.dart';
import '../../../widgets/hero_logo_badge.dart';
import '../../../widgets/open_order_button.dart';
import '../../../core/ui_copy.dart';
import '../../../l10n/app_localizations.dart';

/// «اعرف التكلفة» hero card: rotating room photo, full lockup top-left,
/// Arabic headline, and the «ابدأ طلب جديد» camera-glass CTA.
class HomePriceCard extends StatelessWidget {
  const HomePriceCard({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final BorderRadius buttonRadius = BorderRadius.circular(AppRadius.control);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double cardWidth = constraints.maxWidth;
        return AppCard(
          padding: EdgeInsets.zero,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                const Positioned.fill(child: HeroCarousel()),
                // Dark scrim so the cream text and the logo stay readable.
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.heroScrimTop,
                          AppColors.heroScrimMiddle,
                          AppColors.heroScrimBottom,
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: cardWidth * 0.035,
                  left: cardWidth * 0.035,
                  child: HeroLogoBadge(cardWidth: cardWidth),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        uiCopy(
                          AppLocalizations.of(context),
                          ar: 'اعرف التكلفة',
                          en: 'Know the price',
                        ),
                        style: AppText.of(context).pageTitle
                            .copyWith(
                              color: AppColors.heading,
                              fontFamily: AppText.kufi,
                            )
                            .copyWith(color: AppColors.white),
                      ),
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        uiCopy(
                          AppLocalizations.of(context),
                          ar: 'اختار اللي تحبه وارفع صورته. فريقنا يرجعلك بسعر مفصل',
                          en:
                              'Pick what you like and upload a photo. '
                              'Our team comes back with a detailed price.',
                        ),
                        style: AppText.of(context).body
                            .copyWith(color: AppColors.body)
                            .copyWith(color: AppColors.oak200),
                      ),
                      const SizedBox(height: AppSpace.x3),
                      // The button sizes itself: loose width constraints with
                      // the card width as the bound, so the circle can form.
                      Center(
                        child: OpenOrderButton(
                          height: 44,
                          color: AppColors.accentGold,
                          label: uiCopy(
                            AppLocalizations.of(context),
                            ar: 'ابدأ طلب جديد',
                            en: 'Start a new request',
                          ),
                          labelStyle: Theme.of(context).textTheme.labelLarge!
                              .copyWith(color: AppColors.onPrimary),
                          radius: buttonRadius,
                          onTap: onStart,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
