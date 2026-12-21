import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

/// تبويبات نوع الصور في شيت الصور: «صور التصميم» و«صور المكان».
///
/// المختار بيتعرف بحاجتين بس: لونه بيغمق، وخط رفيع تحته. مفيش خلفية ولا زر.
class PhotosKindTabs extends StatelessWidget {
  const PhotosKindTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// الخط تحت الكلمة واخد نص الشيت (عرض التبويب نفسه).
  static const double _lineHeight = 3;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: text.caption.copyWith(
                          color: i == selectedIndex
                              ? AppColors.primary
                              : AppColors.muted,
                          fontWeight: i == selectedIndex
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s6),
                      AnimatedContainer(
                        duration: AppDuration.fast,
                        width: double.infinity,
                        height: _lineHeight,
                        decoration: BoxDecoration(
                          color: i == selectedIndex
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
