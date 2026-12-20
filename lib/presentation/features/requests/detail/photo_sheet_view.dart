import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../widgets/app_image.dart';

/// صورة واحدة في شيت الطلب.
class OmranSheetPhoto {
  const OmranSheetPhoto({required this.url, this.index});
  final String url;

  /// الرقم الصغير على الصورة (ترتيب العميل). null = من غير رقم.
  final int? index;
}

/// «صور طلبك» — شيت من تحت، على السلم.
class PhotoSheetView extends StatelessWidget {
  const PhotoSheetView({
    super.key,
    required this.photos,
    required this.countLine,
    required this.onAdd,
    required this.onDelete,
    this.title = 'صور طلبك',
    this.hint = 'اسحب لتقلّب · واضغط على الصورة الصغيرة للانتقال',
    this.limitLine,
    this.onOpen,
  });

  final List<OmranSheetPhoto> photos;
  final String countLine;
  final VoidCallback onAdd;
  final VoidCallback onDelete;
  final String title;
  final String hint;
  final String? limitLine;
  final ValueChanged<int>? onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenPadding,
            AppSpace.s8,
            AppSpace.screenPadding,
            AppSpace.s14,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.dashedBorder,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpace.s10),
              Row(
                children: [
                  Text(title, style: AppText.of(context).section),
                  const SizedBox(width: AppSpace.s8),
                  Text(countLine, style: AppText.of(context).tiny),
                ],
              ),
              const SizedBox(height: AppSpace.s10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: AppSpace.s6,
                  mainAxisSpacing: AppSpace.s6,
                ),
                itemBuilder: (context, i) {
                  final p = photos[i];
                  return GestureDetector(
                    onTap: onOpen == null ? null : () => onOpen!(i),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.row),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage(url: p.url),
                          if (p.index != null)
                            PositionedDirectional(
                              top: 4,
                              start: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpace.s6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.badge,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Text(
                                  '${p.index}',
                                  style: AppText.of(context).tiny.copyWith(
                                        color: AppColors.onAccent,
                                        fontSize: AppFont.chip,
                                      ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpace.s8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  limitLine == null ? hint : '$limitLine · $hint',
                  style: AppText.of(context).tiny,
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              Row(
                children: [
                  Expanded(child: _SheetButton(label: 'أضف صور', onTap: onAdd)),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: _SheetButton(
                      label: 'احذف الصورة',
                      onTap: onDelete,
                      danger: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, this.onTap, this.danger = false});

  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: danger ? AppColors.surface : AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: danger
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(
                        color: AppColors.errorBorder, width: AppBorder.focus),
                  )
                : null,
            child: Text(
              label,
              style: AppType.of(context).buttonSecondary.copyWith(
                    color: danger ? AppColors.error : AppColors.onPrimary,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
