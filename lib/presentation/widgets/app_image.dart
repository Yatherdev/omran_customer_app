import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';


/// Cached network image with the Omran placeholder/error tiles. Use for
/// every remote photo - Image.network refetches on every rebuild and is
/// the main source of scroll jank.
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
  });

  final String url;
  final BoxFit fit;
  final int? memCacheWidth;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      memCacheWidth: memCacheWidth,
      placeholder: (_, __) => Container(color: AppColors.oak200),
      errorWidget: (_, __, ___) => Container(
        color: AppColors.oak300,
        child: const Icon(
          Icons.broken_image_outlined,
          color: AppColors.oak500,
        ),
      ),
    );
  }
}
