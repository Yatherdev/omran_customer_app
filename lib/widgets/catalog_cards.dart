import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../widgets/common.dart';
import '../core/theme/theme.dart';

/// Category card: photo first, name, reference-design count (PDF p6).
class CategoryCard extends StatelessWidget {
  const CategoryCard({
    super.key,
    required this.name,
    this.imageUrl,
    this.referenceCount,
    this.onTap,
  });

  final String name;
  final String? imageUrl;
  final int? referenceCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
              child: imageUrl == null
                  ? Container(color: AppColors.oak300)
                  : CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: AppColors.oak200),
                      errorWidget: (_, __, ___) =>
                          Container(color: AppColors.oak300),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.of(context).section),
                if (referenceCount != null)
                  Text('تصميم مرجعي $referenceCount', style: AppText.of(context).caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal category row for C4: thumbnail on the start edge, name and
/// chevron. Rectangular, list-style - used instead of the square grid.
class CategoryRowCard extends StatelessWidget {
  const CategoryRowCard({
    super.key,
    required this.name,
    this.imageUrl,
    this.onTap,
  });

  final String name;
  final String? imageUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.x3),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 72,
                height: 72,
                child: imageUrl == null
                    ? Container(
                        color: AppColors.oak200,
                        child: const Icon(
                          Icons.weekend_outlined,
                          color: AppColors.oak600,
                          size: 30,
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 216,
                        placeholder: (_, __) =>
                            Container(color: AppColors.oak200),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.oak200,
                          child: const Icon(
                            Icons.weekend_outlined,
                            color: AppColors.oak600,
                            size: 30,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Text(
                name,
                style: AppText.of(context).section,
              ),
            ),
            const Icon(Icons.chevron_left, color: AppColors.oak500),
          ],
        ),
      ),
    );
  }
}

/// Factory card: logo circle, name, color count, price tier and sample dots.
class FactoryCard extends StatelessWidget {
  const FactoryCard({
    super.key,
    required this.name,
    required this.colorCount,
    required this.priceTier,
    this.logoUrl,
    this.sampleColors = const [],
    this.catalogYear,
    this.onTap,
  });

  final String name;
  final int colorCount;
  final int priceTier; // 1..3 -> $..$$$
  final String? logoUrl;
  final List<Color> sampleColors;
  final int? catalogYear;
  final VoidCallback? onTap;

  String get _tierLabel => '\$' * priceTier;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          _LogoCircle(logoUrl: logoUrl, name: name),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: AppText.of(context).section,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpace.x2),
                    Text(
                      _tierLabel,
                      style: AppText.of(context).title.copyWith(
                        color: AppColors.accentGold,
                      ),
                    ),
                  ],
                ),
                Text(
                  [
                    if (catalogYear != null) 'كتالوج $catalogYear',
                    '$colorCount لون',
                  ].join(' · '),
                  style: AppText.of(context).caption,
                ),
                if (sampleColors.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.x2),
                  _SampleDots(colors: sampleColors),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_left, color: AppColors.oak500),
        ],
      ),
    );
  }
}

class _LogoCircle extends StatelessWidget {
  const _LogoCircle({required this.logoUrl, required this.name});

  final String? logoUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: AppColors.oak200,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl == null
          ? Center(
              child: Text(
                name.isEmpty ? '' : name.characters.first,
                style: AppText.of(context).section.copyWith(color: AppColors.oak700),
              ),
            )
          : CachedNetworkImage(imageUrl: logoUrl!, fit: BoxFit.cover),
    );
  }
}

class _SampleDots extends StatelessWidget {
  const _SampleDots({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final shown = colors.take(5).toList();
    return Row(
      children: [
        for (var i = 0; i < shown.length; i++) ...[
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: shown[i],
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.hairline),
            ),
          ),
          if (i < shown.length - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }
}

/// Color swatch tile for the factory catalog grid (PDF p6/p19).
class ColorSwatchTile extends StatelessWidget {
  const ColorSwatchTile({
    super.key,
    required this.name,
    required this.code,
    this.swatchColor,
    this.imageUrl,
    this.priceTier,
    this.fromPrice,
    this.onTap,
    this.isSelected = false,
  });

  final String name;
  final String code;
  final Color? swatchColor;
  final String? imageUrl;
  final int? priceTier;

  /// Formatted public board price, e.g. "يبدأ من 1,200 ج.م".
  final String? fromPrice;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: swatchColor ?? AppColors.oak200),
                      errorWidget: (_, __, ___) =>
                          Container(color: swatchColor ?? AppColors.oak300),
                    )
                  : Container(
                      color: swatchColor ?? AppColors.oak300,
                      child: const Icon(
                        Icons.palette_outlined,
                        color: AppColors.oak500,
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: AppText.of(context).bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (priceTier != null)
                      Text(
                        '\$' * priceTier!,
                        style: AppText.of(context).caption.copyWith(
                          color: AppColors.accentGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                Text(code, style: AppText.of(context).tiny),
                if (fromPrice != null)
                  Text(fromPrice!,
                      style: AppText.of(context).tiny
                          .copyWith(color: AppColors.primary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
