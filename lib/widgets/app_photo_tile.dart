import 'dart:io';
import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// Square photo thumbnail with a number badge, used in the photos strip
/// and in the review strip. 58x58, radius 11.
class AppPhotoTile extends StatelessWidget {
  const AppPhotoTile({
    super.key,
    required this.number,
    this.file,
    this.imageUrl,
    this.onTap,
    this.onLongPress,
    this.uploading = false,
    this.failed = false,
  });

  final int number;
  final File? file;
  final String? imageUrl;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool uploading;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: failed ? AppColors.dangerBorder : AppColors.inputBorder),
          color: AppColors.chip,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (file != null)
              Image.file(file!, fit: BoxFit.cover)
            else if (imageUrl != null)
              Image.network(imageUrl!, fit: BoxFit.cover)
            else
              Container(color: AppColors.ground),
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text('$number', style: AppType.of(context).pill.copyWith(color: AppColors.onAccent)),
              ),
            ),
            if (uploading)
              Container(
                color: AppColors.ink.withValues(alpha: 0.45),
                child: const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(AppColors.onAccent)),
                  ),
                ),
              ),
            if (failed)
              Container(
                color: AppColors.dangerBg.withValues(alpha: 0.85),
                child: Icon(Icons.refresh, size: 18, color: AppColors.danger),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dashed "add" tile that sits at the end of the strip.
class AppAddTile extends StatelessWidget {
  const AppAddTile({super.key, this.onTap, this.label});

  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: AppColors.chip,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppColors.border2),
        ),
        child: label == null
            ? const Icon(Icons.add, size: 20, color: AppColors.primary)
            : Center(
                child: Text(label!, style: AppType.of(context).tiny.copyWith(color: AppColors.ink2)),
              ),
      ),
    );
  }
}
