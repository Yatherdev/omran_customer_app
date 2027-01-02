import 'dart:io';
import 'package:flutter/material.dart';
import 'app_image.dart';
import '../core/theme/theme.dart';
import 'dashed_border.dart';
import '../core/formatters.dart';
import '../l10n/app_localizations.dart';

/// 58x58 numbered photo thumbnail used on the upload screen.
/// The number badge sits at the top-start corner, 9px bold, on a 82% ink pill.
/// When there is no photo yet the tile shows the hatch placeholder, never an
/// illustration, an emoji or an avatar: the customer's own image is the content.
class AppThumb extends StatelessWidget {
  const AppThumb({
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
    Widget image;
    if (file != null) {
      image = Image.file(file!, fit: BoxFit.cover, width: AppSize.thumb, height: AppSize.thumb);
    } else if (imageUrl != null) {
      // cacheWidth: الصورة بتتفكّ بمقاس العرض (٧٢px) مش بحجمها الكامل —
      // من غيرها كل thumbnail بيفكّ ١٩٢٠px عشان يعرض مربع صغير.
      image = AppImage(url: imageUrl!, memCacheWidth: 150);
    } else {
      image = const AppHatchFill();
    }
    return Semantics(
      button: onTap != null,
      label: AppLocalizations.of(context).photoNumber(
        AppFormats.of(AppLocalizations.of(context).localeName).digits(number),
      ),
      child: GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: AppSize.thumb,
        height: AppSize.thumb,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          border: Border.all(color: failed ? AppColors.dangerBorder : AppColors.inputBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s1),
                decoration: BoxDecoration(
                  color: AppColors.badge,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(number),
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith( color: AppColors.onAccent),
                ),
              ),
            ),
            if (uploading)
              const ColoredBox(
                color: AppColors.thumbUploadBg,
                child: Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(AppColors.primary)),
                  ),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

/// The dashed «add another photo» tile that closes the strip.
class AppAddThumb extends StatelessWidget {
  const AppAddThumb({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).addPhotoLabel,
      child: GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: const DashedBorderPainter(
          color: AppColors.dashed,
          radius: AppRadius.thumb,
          strokeWidth: 1.5,
          dash: 5,
          gap: 3,
        ),
        child: Container(
          width: AppSize.thumb,
          height: AppSize.thumb,
          decoration: BoxDecoration(
            color: AppColors.chip,
            borderRadius: BorderRadius.circular(AppRadius.thumb),
          ),
          child: const Icon(Icons.add, size: AppIconSize.md, color: AppColors.primary),
        ),
      ),
      ),
    );
  }
}

/// Horizontal strip of thumbnails plus the add tile. Gap 7.
class AppThumbStrip extends StatelessWidget {
  const AppThumbStrip({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.s7),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Diagonal hatch used wherever a photo is not loaded yet.
class AppHatchFill extends StatelessWidget {
  const AppHatchFill({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: const _HatchPainter(), child: const SizedBox.expand());
  }
}

class _HatchPainter extends CustomPainter {
  const _HatchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.thumbFill1);
    final paint = Paint()
      ..color = AppColors.thumbFill2
      ..strokeWidth = 8;
    for (var x = -size.height; x < size.width + size.height; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
