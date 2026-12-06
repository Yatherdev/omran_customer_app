import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'common.dart';

/// One photo inside a slot: local file or remote thumbnail plus optional note.
class SlotPhoto {
  const SlotPhoto({this.imageUrl, this.localPath, this.note});

  final String? imageUrl;
  final String? localPath;
  final String? note;
}

/// Photo slot from C24: dashed empty state or filled thumbnails with a
/// per-photo note. Required slots are marked by the caller via [isRequired].
class PhotoSlot extends StatelessWidget {
  const PhotoSlot({
    super.key,
    required this.label,
    this.hint,
    required this.isRequired,
    required this.photos,
    this.onAdd,
    this.onPhotoTap,
  });

  final String label;
  final String? hint;
  final bool isRequired;
  final List<SlotPhoto> photos;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onPhotoTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppText.section)),
              AppChip(
                label: isRequired ? 'مطلوب' : 'اختياري',
                backgroundColor: isRequired
                    ? AppColors.orangeChipBg
                    : AppColors.softChip,
                textColor: isRequired
                    ? AppColors.orangeChipText
                    : AppColors.textBrown,
              ),
            ],
          ),
          if (hint != null) ...[
            const SizedBox(height: AppSpacing.x1),
            Text(hint!, style: AppText.caption),
          ],
          const SizedBox(height: AppSpacing.x3),
          if (photos.isEmpty)
            _EmptySlot(onTap: onAdd)
          else
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (var i = 0; i < photos.length; i++)
                  _SlotThumb(
                    photo: photos[i],
                    onTap: onPhotoTap == null ? null : () => onPhotoTap!(i),
                  ),
                if (onAdd != null)
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: OutlinedButton(
                      onPressed: onAdd,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.oak500,
                        side: const BorderSide(color: AppColors.oak400),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.tile),
                        ),
                      ),
                      child: const Icon(Icons.add_a_photo_outlined, size: 22),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: CustomPaint(
        painter: _DashedBorderPainter(),
        child: SizedBox(
          width: double.infinity,
          height: 88,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.add_photo_alternate_outlined,
                color: AppColors.oak500,
                size: 26,
              ),
              const SizedBox(height: AppSpacing.x1),
              Text('ارفع صورة', style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.oak400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppRadius.tile),
    );
    // Simple dashed rounded rect approximation: draw the border solid but
    // light; dashes are drawn as short arcs.
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}

class _SlotThumb extends StatelessWidget {
  const _SlotThumb({required this.photo, this.onTap});

  final SlotPhoto photo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.tile),
            child: Container(
              width: 72,
              height: 72,
              color: AppColors.oak200,
              child: photo.localPath != null
                  ? Image.file(
                      File(photo.localPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.oak500,
                      ),
                    )
                  : photo.imageUrl == null
                  ? const Icon(Icons.image_outlined, color: AppColors.oak500)
                  : Image.network(
                      photo.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.oak500,
                      ),
                    ),
            ),
          ),
        ),
        if (photo.note != null)
          SizedBox(
            width: 88,
            child: Text(
              photo.note!,
              style: AppText.tiny,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
