import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// One numbered pin drawn over a photo (expert notes, C18/S16).
class PhotoPin {
  const PhotoPin({required this.id, required this.position, this.note});

  final int id;
  final Alignment position;
  final String? note;
}

/// Photo viewer with numbered pins and an optional before/after slider
/// (C17/C18/C20). Before/after uses two image URLs and a draggable divider.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.imageUrl,
    this.beforeImageUrl,
    this.afterImageUrl,
    this.pins = const [],
    this.onPinTap,
  });

  final String imageUrl;
  final String? beforeImageUrl;
  final String? afterImageUrl;
  final List<PhotoPin> pins;
  final ValueChanged<int>? onPinTap;

  bool get hasBeforeAfter => beforeImageUrl != null && afterImageUrl != null;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          color: AppColors.oak900,
          child: widget.hasBeforeAfter
              ? _BeforeAfter(
                  split: _split,
                  onChanged: (v) => setState(() => _split = v),
                  beforeUrl: widget.beforeImageUrl!,
                  afterUrl: widget.afterImageUrl!,
                )
              : _Single(
                  imageUrl: widget.imageUrl,
                  pins: widget.pins,
                  onPinTap: widget.onPinTap,
                ),
        ),
      ),
    );
  }
}

class _Single extends StatelessWidget {
  const _Single({required this.imageUrl, required this.pins, this.onPinTap});

  final String imageUrl;
  final List<PhotoPin> pins;
  final ValueChanged<int>? onPinTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: AppColors.oak700),
        ),
        for (final pin in pins)
          Align(
            alignment: pin.position,
            child: _PinBadge(
              id: pin.id,
              note: pin.note,
              onTap: onPinTap == null ? null : () => onPinTap!(pin.id),
            ),
          ),
      ],
    );
  }
}

class _BeforeAfter extends StatelessWidget {
  const _BeforeAfter({
    required this.split,
    required this.onChanged,
    required this.beforeUrl,
    required this.afterUrl,
  });

  final double split;
  final ValueChanged<double> onChanged;
  final String beforeUrl;
  final String afterUrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: (d) =>
              onChanged((d.localPosition.dx / width).clamp(0.05, 0.95)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(afterUrl, fit: BoxFit.cover),
              ClipRect(
                clipper: _LeftClip(split),
                child: Image.network(beforeUrl, fit: BoxFit.cover),
              ),
              PositionedDirectional(
                start: width * split - 1,
                top: 0,
                bottom: 0,
                child: Container(width: 2, color: AppColors.white),
              ),
              PositionedDirectional(
                start: width * split - 18,
                top: 0,
                bottom: 0,
                child: const Center(
                  child: Icon(
                    Icons.drag_handle,
                    color: AppColors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LeftClip extends CustomClipper<Rect> {
  _LeftClip(this.split);

  final double split;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * split, size.height);

  @override
  bool shouldReclip(_LeftClip old) => old.split != split;
}

class _PinBadge extends StatelessWidget {
  const _PinBadge({required this.id, this.note, this.onTap});

  final int id;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                color: AppColors.accentGold,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$id',
                style: AppText.tiny.copyWith(
                  color: AppColors.deepText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (note != null)
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x1,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  note!,
                  style: AppText.tiny,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
