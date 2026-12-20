import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/app_image.dart';

/// «صور التصميم»: مربع رفع، شبكة صور بمربع إضافة، وشريط رفع.
class RoomCameraView extends StatelessWidget {
  const RoomCameraView({
    super.key,
    required this.urls,
    required this.onAdd,
    required this.onDelete,
    required this.hint,
    this.intro,
    this.uploaded,
    this.uploadTotal,
    this.maxPhotos = 8,
    this.onDone,
    this.doneLabel = 'كمّل للملاحظات',
    this.busy = false,
  });

  final List<String> urls;
  final VoidCallback onAdd;
  final ValueChanged<int> onDelete;
  final String hint;
  final String? intro;
  final int? uploaded;
  final int? uploadTotal;
  final int maxPhotos;
  final VoidCallback? onDone;
  final String doneLabel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final canAdd = urls.length < maxPhotos;
    final total = uploadTotal ?? 0;
    final progress = total == 0 ? null : ((uploaded ?? 0) / total).clamp(0.0, 1.0);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
              InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s12, vertical: AppSpace.s16),
                  decoration: BoxDecoration(
                    color: AppColors.cardTop,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(color: AppColors.dashedBorder),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.photo_camera_outlined,
                          size: AppIconSize.xxl, color: AppColors.primary),
                      const SizedBox(height: AppSpace.s6),
                      Text('ارفع صور الأوضة من جهازك',
                          textAlign: TextAlign.center,
                          style: text.caption.copyWith(color: AppColors.muted).copyWith(
                              color: AppColors.heading)),
                      const SizedBox(height: AppSpace.s2),
                      Text(hint, textAlign: TextAlign.center, style: text.caption.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
              if (intro != null) ...[
                const SizedBox(height: AppSpace.s10),
                Text(intro!,
                    style: text.caption.copyWith(color: AppColors.muted)),
              ],
              const SizedBox(height: AppSpace.s10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: urls.length + (canAdd ? 1 : 0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: AppSpace.s6,
                  mainAxisSpacing: AppSpace.s6,
                ),
                itemBuilder: (context, i) {
                  if (i >= urls.length) {
                    return InkWell(
                      onTap: onAdd,
                      borderRadius: BorderRadius.circular(AppRadius.row),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.cardTop,
                          borderRadius: BorderRadius.circular(AppRadius.row),
                          border: Border.all(
                              color: AppColors.dashedBorder,
                              width: AppBorder.focus),
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: AppIconSize.lg, color: AppColors.primary),
                      ),
                    );
                  }
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(url: urls[i]),
                        PositionedDirectional(
                          top: 4,
                          start: 4,
                          child: GestureDetector(
                            onTap: () => onDelete(i),
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: const BoxDecoration(
                                color: AppColors.badge,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded,
                                  size: AppIconSize.xs,
                                  color: AppColors.onAccent),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              if (progress != null) ...[
                const SizedBox(height: AppSpace.s12),
                Row(
                  children: [
                    Text('بنرفع ${uploaded ?? 0} من $total', style: text.caption.copyWith(color: AppColors.muted)),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: AppColors.stepTrack,
                          valueColor:
                              const AlwaysStoppedAnimation(AppColors.stepDone),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (onDone != null)
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              AppSpace.s10,
              AppSpace.screenPadding,
              AppSpace.s14,
            ),
            decoration: const BoxDecoration(
              color: AppColors.page,
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: SizedBox(
              height: AppSize.button,
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : onDone,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onAccent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button)),
                ),
                child: Text(doneLabel,
                    style: AppText.of(context)
                        .button
                        .copyWith(color: AppColors.onAccent)),
              ),
            ),
          ),
      ],
    );
  }
}
