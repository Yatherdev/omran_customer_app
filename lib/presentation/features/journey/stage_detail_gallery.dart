part of 'stage_detail_screen.dart';

/// صورة المرحلة الكبيرة — وهي نفسها معرض الصور: الصور بتتسحب جواها،
/// وشارة عدد الصور فوق على الشمال والتاريخ تحت على الشمال.
class _StagePhoto extends StatefulWidget {
  const _StagePhoto({required this.urls, required this.imageFor});

  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  State<_StagePhoto> createState() => _StagePhotoState();
}

class _StagePhotoState extends State<_StagePhoto> {
  final PageController _controller = PageController();
  int _at = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final urls = widget.urls;
    if (urls.isEmpty) {
      return AspectRatio(
        aspectRatio: _kGalleryAspectRatio,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kGalleryRadius),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.accentSoft, AppColors.cardTop],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const TintedIcon(
                icon: Icons.photo_camera_outlined,
                color: AppColors.primary,
                tint: AppColors.card,
                size: _kGalleryEmptyIconSize,
              ),
              const SizedBox(height: AppSpace.s12),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.s24,
                ),
                child: Text(
                  AppLocalizations.of(context).prodNoStagePhotos,
                  textAlign: TextAlign.center,
                  style: text.body.copyWith(
                    color: AppColors.heading,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: _kGalleryAspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_kGalleryRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: urls.length,
              onPageChanged: (i) => setState(() => _at = i),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => openPhotoViewer(
                  context,
                  urls: urls,
                  initial: i,
                  imageBuilder: widget.imageFor,
                ),
                child: widget.imageFor(urls[i]),
              ),
            ),
            PositionedDirectional(
              top: AppSpace.s10,
              start: AppSpace.s10,
              child: _PhotoChip(
                icon: Icons.photo_library_outlined,
                text: urls.length == 1
                    ? AppLocalizations.of(context).prodOnePhoto
                    : AppLocalizations.of(context).prodPhotoOf(
                AppFormats.of(AppLocalizations.of(context).localeName)
                    .digits(_at + 1),
                AppFormats.of(AppLocalizations.of(context).localeName)
                    .digits(urls.length),
              ),
              ),
            ),
            if (urls.length > 1)
              PositionedDirectional(
                bottom: AppSpace.s10,
                end: AppSpace.s10,
                child: _PhotoChip(
                  icon: Icons.swipe_left_outlined,
                  text: AppLocalizations.of(context).prodSwipe,
                  small: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhotoChip extends StatelessWidget {
  const _PhotoChip({required this.icon, required this.text, this.small = false});

  final IconData icon;
  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.s8,
        vertical: AppSpace.s4,
      ),
      decoration: BoxDecoration(
        color: AppColors.proofCloseBg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: small ? 12 : 13, color: AppColors.white),
          const SizedBox(width: AppSpace.s5),
          Text(
            text,
            style: AppText.of(
              context,
            ).caption.copyWith(color: AppColors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

