part of 'complaint_screen.dart';

/// strip صور الشكوى: معاينات محلية + زرار إضافة لحد ٣ صور.
class _ComplaintPhotos extends StatelessWidget {
  const _ComplaintPhotos({
    required this.previews,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> previews;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).complaintPhotosOptional,
          style: AppText.of(context).body.copyWith(color: AppColors.body),
        ),
        const SizedBox(height: AppSpace.x2),
        Wrap(
          spacing: AppSpace.x2,
          runSpacing: AppSpace.x2,
          children: [
            for (var i = 0; i < previews.length; i++)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.banner),
                    // معاينة محلية: الصورة على الجهاز مش على الشبكة.
                    child: Image.file(
                      File(previews[i]),
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 72,
                        height: 72,
                        color: AppColors.oak200,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    child: GestureDetector(
                      onTap: () => onRemove(i),
                      child: Container(
                        decoration: const BoxDecoration(
                          color: AppColors.clay700,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(AppSpace.s2),
                        child: const Icon(
                          Icons.close,
                          size: AppIconSize.sm,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (canAdd)
              InkWell(
                onTap: onAdd,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.oak400,
                      style: BorderStyle.solid,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.banner),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.photo_camera_outlined,
                        color: AppColors.oak600,
                      ),
                      Text(
                        AppLocalizations.of(context).complaintAddPhoto,
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          AppLocalizations.of(context).complaintPhotoLimit,
          style: AppText.of(context).caption.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}

class _OptionalChip extends StatelessWidget {
  const _OptionalChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
      decoration: BoxDecoration(
        color: AppColors.oak100,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Text(
        AppLocalizations.of(context).optional,
        style: AppText.of(context).caption.copyWith(color: AppColors.muted),
      ),
    );
  }
}
