import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'common.dart';

/// Category card: photo first, name, reference-design count (PDF p6).
class OmranCategoryCard extends StatelessWidget {
  const OmranCategoryCard({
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
    return OmranCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(OmranRadius.card),
              ),
              child: imageUrl == null
                  ? Container(color: OmranColors.oak300)
                  : CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: OmranColors.oak200),
                      errorWidget: (_, __, ___) =>
                          Container(color: OmranColors.oak300),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(OmranSpace.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: OmranText.section),
                if (referenceCount != null)
                  Text('تصميم مرجعي $referenceCount', style: OmranText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Factory card: logo circle, name, color count, price tier and sample dots.
class OmranFactoryCard extends StatelessWidget {
  const OmranFactoryCard({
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
    return OmranCard(
      onTap: onTap,
      child: Row(
        children: [
          _LogoCircle(logoUrl: logoUrl, name: name),
          const SizedBox(width: OmranSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: OmranText.section,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: OmranSpace.x2),
                    Text(
                      _tierLabel,
                      style: OmranText.title.copyWith(
                        color: OmranColors.accentGold,
                      ),
                    ),
                  ],
                ),
                Text(
                  [
                    if (catalogYear != null) 'كتالوج $catalogYear',
                    '$colorCount لون',
                  ].join(' · '),
                  style: OmranText.caption,
                ),
                if (sampleColors.isNotEmpty) ...[
                  const SizedBox(height: OmranSpace.x2),
                  _SampleDots(colors: sampleColors),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_left, color: OmranColors.oak500),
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
        color: OmranColors.oak200,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl == null
          ? Center(
              child: Text(
                name.isEmpty ? '' : name.characters.first,
                style: OmranText.section.copyWith(color: OmranColors.oak700),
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
              border: Border.all(color: OmranColors.border),
            ),
          ),
          if (i < shown.length - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }
}

/// Color swatch tile for the factory catalog grid (PDF p6/p19).
class OmranColorSwatchTile extends StatelessWidget {
  const OmranColorSwatchTile({
    super.key,
    required this.name,
    required this.code,
    this.swatchColor,
    this.imageUrl,
    this.priceTier,
    this.onTap,
    this.isSelected = false,
  });

  final String name;
  final String code;
  final Color? swatchColor;
  final String? imageUrl;
  final int? priceTier;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return OmranCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(OmranRadius.card),
              ),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: swatchColor ?? OmranColors.oak200),
                      errorWidget: (_, __, ___) =>
                          Container(color: swatchColor ?? OmranColors.oak300),
                    )
                  : Container(
                      color: swatchColor ?? OmranColors.oak300,
                      child: const Icon(
                        Icons.palette_outlined,
                        color: OmranColors.oak500,
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(OmranSpace.x2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: OmranText.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (priceTier != null)
                      Text(
                        '\$' * priceTier!,
                        style: OmranText.caption.copyWith(
                          color: OmranColors.accentGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                Text(code, style: OmranText.tiny),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
